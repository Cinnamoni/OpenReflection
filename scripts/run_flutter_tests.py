# SPDX-License-Identifier: GPL-3.0-only
"""Run a deterministic, duration-balanced partition of the full Flutter suite."""
import argparse
from collections import Counter
import json
import math
import re
import os
from pathlib import Path
import subprocess
import time

from flutter_regression_manifest import BASELINE

# Approximate seconds from warm PR run 51402440457; split suites use their
# original per-test spans. New suites get a conservative default automatically.
WEIGHTS = {
    'auto_motion_test.dart': 3,
    'auto_ranking_test.dart': 1,
    'calibration_test.dart': 6,
    'catalog_names_test.dart': 1,
    'default_profile_test.dart': 4,
    'design_test.dart': 2,
    'editor_logic_test.dart': 1,
    'editor_options_test.dart': 1,
    'editor_preview_test.dart': 11,
    'editor_test.dart': 9,
    'help_localization_test.dart': 10,
    'help_search_test.dart': 5,
    'help_test.dart': 4,
    'home_failures_test.dart': 8,
    'home_gallery_test.dart': 11,
    'home_grid_state_test.dart': 9,
    'home_language_test.dart': 7,
    'home_library_test.dart': 9,
    'home_navigation_test.dart': 8,
    'home_refinement_test.dart': 8,
    'inspection_test.dart': 2,
    'languages_test.dart': 4,
    'launch_animation_test.dart': 2,
    'neon_frame_test.dart': 1,
    'operation_mosaic_test.dart': 1,
    'project_limit_test.dart': 4,
    'skipper_table_test.dart': 1,
    'transfer_motion_test.dart': 4,
    'updates_test.dart': 3,
}
# Scale known duration estimates when a suite grows. For new files, approximate
# widget setup, pumping and suite compilation cost from the source.
BASELINE_SIZES = {
    'test/auto_motion_test.dart': 15829,
    'test/auto_ranking_test.dart': 3513,
    'test/calibration_test.dart': 8744,
    'test/catalog_names_test.dart': 4706,
    'test/default_profile_test.dart': 9280,
    'test/design_test.dart': 4520,
    'test/editor_logic_test.dart': 8733,
    'test/editor_options_test.dart': 3019,
    'test/editor_preview_test.dart': 33434,
    'test/editor_test.dart': 22004,
    'test/help_localization_test.dart': 9978,
    'test/help_search_test.dart': 3289,
    'test/help_test.dart': 2622,
    'test/home_failures_test.dart': 15332,
    'test/home_gallery_test.dart': 29998,
    'test/home_grid_state_test.dart': 19632,
    'test/home_language_test.dart': 21824,
    'test/home_library_test.dart': 29554,
    'test/home_navigation_test.dart': 5993,
    'test/home_refinement_test.dart': 8445,
    'test/inspection_test.dart': 2773,
    'test/languages_test.dart': 4274,
    'test/launch_animation_test.dart': 11433,
    'test/neon_frame_test.dart': 2541,
    'test/operation_mosaic_test.dart': 9273,
    'test/project_limit_test.dart': 3235,
    'test/skipper_table_test.dart': 8433,
    'test/transfer_motion_test.dart': 22123,
    'test/updates_test.dart': 7254,
}
# Expensive suites often loop over locales, render snapshots or perform
# multiple navigations in a single testWidgets body. Static call counts miss
# those costs. Median summed test seconds, rounded, from four-worker runs
# 52663795272, 52661825185 and 52660905389. Use floors, never a file list
# for discovery. One planning unit approximates three worker-seconds.
SLOW_SUITE_SECONDS = {
    'test/editor_auto_saved_score_identity_test.dart': 13,
    'test/editor_auto_suggestion_resize_test.dart': 13,
    'test/editor_catalogue_view_motion_test.dart': 14,
    'test/editor_mode_handoff_motion_test.dart': 15,
    'test/editor_preview_test.dart': 24,
    'test/editor_test.dart': 22,
    'test/editor_tool_handoff_motion_test.dart': 15,
    'test/editor_tools_successor_motion_test.dart': 14,
    'test/frame_rating_handoff_motion_test.dart': 13,
    'test/help_auto_workflow_test.dart': 27,
    'test/help_calibration_motion_test.dart': 22,
    'test/help_collage_workflow_test.dart': 22,
    'test/help_compare_workflow_test.dart': 19,
    'test/help_favourites_gallery_test.dart': 32,
    'test/help_home_shelf_test.dart': 16,
    'test/help_ideal_softening_test.dart': 55,
    'test/help_lab_workflow_test.dart': 22,
    'test/help_library_comparison_test.dart': 23,
    'test/help_local_workflow_test.dart': 25,
    'test/help_localization_test.dart': 71,
    'test/help_new_editor_tools_test.dart': 37,
    'test/help_pattern_comparison_test.dart': 26,
    'test/help_precision_workflow_test.dart': 34,
    'test/help_projects_workflow_test.dart': 71,
    'test/help_reading_workflow_test.dart': 17,
    'test/help_refined_profile_test.dart': 33,
    'test/help_saved_looks_workflow_test.dart': 21,
    'test/help_search_test.dart': 15,
    'test/help_settings_motion_modes_test.dart': 23,
    'test/help_test.dart': 14,
    'test/help_windows_auto_test.dart': 36,
    'test/help_windows_collage_test.dart': 23,
    'test/help_windows_first_save_test.dart': 17,
    'test/help_windows_lab_test.dart': 22,
    'test/help_windows_library_navigation_test.dart': 40,
    'test/help_windows_saved_photos_test.dart': 53,
    'test/home_failures_test.dart': 14,
    'test/home_gallery_test.dart': 19,
    'test/home_grid_state_test.dart': 19,
    'test/home_language_test.dart': 18,
    'test/home_library_test.dart': 19,
    'test/home_return_continuity_test.dart': 15,
    'test/library_collection_motion_test.dart': 14,
    'test/library_comparison_selection_motion_test.dart': 15,
    'test/library_gallery_presentation_motion_test.dart': 13,
    'test/library_museum_gallery_test.dart': 19,
    'test/library_storage_handoff_motion_test.dart': 13,
    'test/windows_adjustment_panel_motion_test.dart': 17,
    'test/windows_desktop_commands_test.dart': 19,
    'test/windows_library_thumbnail_size_test.dart': 18,
    'test/windows_library_views_test.dart': 13,
    'test/windows_preview_crossfade_test.dart': 16,
}
TARGET_SHARD_WEIGHT = 14
MAX_SHARDS = 24


def estimate_weight(path, source):
    measured = math.ceil(SLOW_SUITE_SECONDS.get(path, 0) / 3)
    return max(measured, source_weight(path, source))


def source_weight(path, source):
    name = Path(path).name
    if path in BASELINE_SIZES:
        original = WEIGHTS.get(name, 2)
        return max(original, math.ceil(original * len(source) / BASELINE_SIZES[path]))
    widgets = len(re.findall(r'\btestWidgets\s*\(', source))
    tests = len(re.findall(r'\btest\s*\(', source))
    pumps = len(re.findall(r'\bpump(?:AndSettle|Widget)?\s*\(', source))
    return max(2, math.ceil(1 + widgets * .25 + tests * .08 + pumps * .05))


def choose_shards(weights, capacity=MAX_SHARDS):
    if not 1 <= capacity <= MAX_SHARDS:
        raise ValueError("Invalid shard capacity")
    if not weights or any(value <= 0 for value in weights.values()):
        raise ValueError('No positive suite weights')
    return min(len(weights), capacity,
               max(3, math.ceil(sum(weights.values()) / TARGET_SHARD_WEIGHT)))

def slot_matrix(value):
    slots = json.loads(value) if value else list(range(MAX_SHARDS))
    if (not isinstance(slots, list) or not slots
            or any(type(i) is not int for i in slots) or slots != list(range(len(slots)))
            or len(slots) > MAX_SHARDS):
        raise ValueError('CI slots must be contiguous JSON integers starting at zero')
    return slots


def partition(paths, count, weights=None):
    """Longest estimated suites first; every discovered file appears once."""
    if count < 1 or len(paths) < count or len(set(paths)) != len(paths):
        raise ValueError('Invalid shard count or duplicate test paths')
    shards = [[] for _ in range(count)]
    loads = [0] * count
    weight = (lambda path: weights[path]) if weights is not None else (lambda path: WEIGHTS.get(Path(path).name, 2))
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
    parser.add_argument('--plan', action='store_true', help='Emit the automatically scaled CI matrix')
    parser.add_argument('--slot', type=int, help='Plan inside a reserved CI slot')
    parser.add_argument('--slots-json', default=os.environ.get('FLUTTER_TEST_SLOTS'),
                        help='Contiguous JSON array of available CI slots')
    parser.add_argument('--shards', type=int, default=1)
    parser.add_argument('--index', type=int, default=0)
    parser.add_argument('--workers', type=int, default=min(4, os.cpu_count() or 1))
    options = parser.parse_args()
    paths = sorted(p.as_posix() for p in Path('test').rglob('*_test.dart') if p.is_file())
    missing = set(BASELINE) - set(paths)
    snapshot = 'test/windows_workspace_snapshot_test.dart'
    if snapshot not in paths:
        missing.add(snapshot)
    if missing:
        parser.error(f'Regression suite removed: {sorted(missing)}')
    weights = {path: estimate_weight(path, Path(path).read_text(encoding='utf-8')) for path in paths}
    if options.plan:
        try:
            slots = slot_matrix(options.slots_json)
        except ValueError as error:
            parser.error(str(error))
        if options.slot is not None and options.slot not in slots:
            parser.error('CI slot not present in capacity list')
        count = choose_shards(weights, len(slots))
        shards = partition(paths, count, weights)
        for index, files in enumerate(shards):
            print(f'Shard {index}: estimated weight {sum(weights[f] for f in files)}, {len(files)} suites')
        matrix = json.dumps(list(range(count)), separators=(',', ':'))
        if os.environ.get('GITHUB_OUTPUT'):
            with open(os.environ['GITHUB_OUTPUT'], 'a', encoding='utf-8') as output:
                output.write(f'count={count}\nmatrix={matrix}\n')
                if options.slot is not None:
                    output.write(f'active={str(options.slot < count).lower()}\n')
        print(f'Matrix: {matrix}')
        return 0
    if not 0 <= options.index < options.shards or options.workers < 1:
        parser.error('Invalid index or worker count')
    files = partition(paths, options.shards, weights)[options.index]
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
    if snapshot in files and not results.completed[(
            snapshot, 'Windows workspace screenshot and pane boundaries (variant: TargetPlatform.windows)')]:
        problems.append('Required Windows workspace screenshot did not pass')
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
    from windows_ui_report import report
    summary.extend(report(results, options.index))
    # Keep per-file timings available through normal job logs, including
    # suites with repeated names. Job summaries alone are hard to aggregate.
    print('Flutter suite seconds: ' + json.dumps(
        {path: round(value, 2) for path, value in results.durations.items()}, sort_keys=True))
    print(f'Flutter shard completed: {passed} passed, {skipped} skipped, {elapsed:.2f}s', flush=True)
    if os.environ.get('GITHUB_STEP_SUMMARY'):
        with open(os.environ['GITHUB_STEP_SUMMARY'], 'a', encoding='utf-8') as output:
            output.write('\n'.join(summary) + '\n')
    for problem in problems:
        print(problem, flush=True)
    return status or int(bool(problems))


if __name__ == '__main__':
    raise SystemExit(main())
