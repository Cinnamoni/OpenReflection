# SPDX-License-Identifier: GPL-3.0-only
"""Run a deterministic, duration-balanced partition of the full Flutter suite."""
import argparse
from collections import Counter
import json
import os
from pathlib import Path
import subprocess
import time

from flutter_regression_manifest import BASELINE

# Approximate seconds from main run 51395271385; split suites use their
# original per-test spans. New suites get a conservative default automatically.
WEIGHTS = {
    'home_refinement_test.dart': 8, 'home_gallery_test.dart': 8,
    'home_library_test.dart': 7, 'home_language_test.dart': 5,
    'home_navigation_test.dart': 6, 'editor_test.dart': 17,
    'editor_logic_test.dart': 1, 'help_test.dart': 17,
    'languages_test.dart': 4, 'transfer_motion_test.dart': 3,
    'default_profile_test.dart': 3, 'launch_animation_test.dart': 2,
    'calibration_test.dart': 2,
}


def partition(paths, count):
    """Longest estimated suites first; every discovered file appears once."""
    if count < 1 or len(paths) < count or len(set(paths)) != len(paths):
        raise ValueError('Invalid shard count or duplicate test paths')
    shards = [[] for _ in range(count)]
    loads = [0] * count
    weight = lambda path: WEIGHTS.get(Path(path).name, 2)
    for path in sorted(paths, key=lambda p: (-weight(p), p)):
        index = min(range(count), key=lambda i: (loads[i], i))
        shards[index].append(path)
        loads[index] += weight(path)
    return shards


class Results:
    """Consume the Dart test JSON event protocol, ignoring hidden load tests."""
    def __init__(self, directory, paths):
        self.directory = Path(directory).resolve()
        self.paths = set(paths)
        self.suites = {}
        self.started = {}
        self.completed = Counter()
        self.skipped = Counter()
        self.failed = Counter()
        self.durations = {}
        self.done = False

    def event(self, event):
        kind = event.get('type')
        if kind == 'suite':
            suite = event['suite']
            path = Path(suite['path'])
            path = (self.directory / path).resolve()
            self.suites[suite['id']] = path.relative_to(self.directory).as_posix()
        elif kind == 'testStart':
            test = event['test']
            self.started[test['id']] = (test, event['time'])
        elif kind == 'testDone' and not event.get('hidden', False):
            test, start = self.started[event['testID']]
            path = self.suites[test['suiteID']]
            key = (path, test['name'])
            duration = max(0, event['time'] - start) / 1000
            self.durations[path] = self.durations.get(path, 0) + duration
            if event.get('skipped', False):
                self.skipped[key] += 1
                print(f'SKIP {path}: {test["name"]}', flush=True)
            elif event['result'] == 'success':
                self.completed[key] += 1
                print(f'PASS {path}: {test["name"]} ({duration:.2f}s)', flush=True)
            else:
                self.failed[key] += 1
                print(f'FAIL {path}: {test["name"]}', flush=True)
        elif kind == 'error':
            print(event.get('error', ''), event.get('stackTrace', ''), sep='\n', flush=True)
        elif kind == 'print':
            print(event.get('message', ''), flush=True)
        elif kind == 'done':
            self.done = event.get('success') is True

    def problems(self, baseline):
        expected = Counter((path, name) for path, names in baseline.items()
                           if path in self.paths for name in names)
        missing = expected - self.completed
        observed = self.completed + self.skipped + self.failed
        seen_paths = {path for path, _ in observed}
        problems = [f'Missing passing regression: {path}: {name} ({count})'
                    for (path, name), count in sorted(missing.items())]
        problems += [f'No tests reported: {p}' for p in sorted(self.paths - seen_paths)]
        problems += [f'Unexpected suite: {p}' for p in sorted(seen_paths - self.paths)]
        if self.failed or not self.done:
            problems.append('Flutter did not report a successful complete run')
        return problems


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--shards', type=int, default=1)
    parser.add_argument('--index', type=int, default=0)
    parser.add_argument('--workers', type=int, default=min(4, os.cpu_count() or 1))
    options = parser.parse_args()
    paths = sorted(p.as_posix() for p in Path('test').rglob('*_test.dart') if p.is_file())
    missing = set(BASELINE) - set(paths)
    if missing:
        parser.error(f'Regression suite removed: {sorted(missing)}')
    if not 0 <= options.index < options.shards or options.workers < 1:
        parser.error('Invalid index or worker count')
    files = partition(paths, options.shards)[options.index]
    print(f'Shard {options.index + 1}/{options.shards}, {options.workers} workers: {files}', flush=True)
    start = time.monotonic()
    results = Results(Path.cwd(), files)
    command = ['flutter', 'test', '--no-pub', '--reporter', 'json',
               '--concurrency', str(options.workers), *files]
    with subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          text=True, encoding='utf-8', errors='replace') as process:
        for line in process.stdout:
            try:
                event = json.loads(line)
            except json.JSONDecodeError:
                print(line, end='', flush=True)
                continue
            if isinstance(event, dict):
                results.event(event)
            else:
                print(line, end='', flush=True)
        status = process.wait()
    elapsed = time.monotonic() - start
    problems = results.problems(BASELINE)
    passed = sum(results.completed.values())
    skipped = sum(results.skipped.values())
    baseline_count = sum(len(BASELINE.get(path, [])) for path in files)
    summary = [
        f'## Flutter shard {options.index + 1}/{options.shards}',
        f'- Workers: {options.workers}',
        f'- Test command wall time: {elapsed:.2f}s',
        f'- Passed: {passed}; skipped: {skipped}; required regressions: {baseline_count}',
        '- Slowest suites (sum of test durations, not parallel wall time):',
    ]
    for path, seconds in sorted(results.durations.items(), key=lambda item: -item[1]):
        summary.append(f'  - {path}: {seconds:.2f}s')
    print(f'Flutter shard completed: {passed} passed, {skipped} skipped, {elapsed:.2f}s', flush=True)
    if os.environ.get('GITHUB_STEP_SUMMARY'):
        with open(os.environ['GITHUB_STEP_SUMMARY'], 'a', encoding='utf-8') as output:
            output.write('\n'.join(summary) + '\n')
    for problem in problems:
        print(problem, flush=True)
    return status or int(bool(problems))


if __name__ == '__main__':
    raise SystemExit(main())
