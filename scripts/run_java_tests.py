# SPDX-License-Identifier: GPL-3.0-only
"""Run independent Java checks in bounded, isolated JVMs. JAVA_TEST_WORKERS=1 for serial debugging."""
from concurrent.futures import ThreadPoolExecutor, as_completed
import os
from pathlib import Path
import subprocess
import sys
from time import monotonic

started = monotonic()
classpath, package, *files = sys.argv[1:]
cpus = len(os.sched_getaffinity(0)) if hasattr(os, "sched_getaffinity") else (os.cpu_count() or 1)
workers = int(os.environ.get("JAVA_TEST_WORKERS", min(4, cpus)))
java = ["java", "-ea", "-cp", classpath]
tests = [Path(path).stem for path in files]
sage = "SageSceneCheck"
groups = subprocess.check_output(java + [package + "." + sage, "--list"], text=True).split()
if not groups or len(groups) != len(set(groups)):
    sys.exit("Invalid scene test groups")

# Start the expensive checks first so shorter checks fill idle slots.
tests.remove(sage)
tests.remove("NightLanternCheck")
tasks = [("NightLanternCheck",)] + [(sage, group) for group in reversed(groups)]
tasks.extend((name,) for name in tests)


def run(task):
    start = monotonic()
    result = subprocess.run(java + [package + "." + task[0], *task[1:]],
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    return result, monotonic() - start


print(f"[java-ci] {len(files)} tests, {len(tasks)} tasks, {workers} workers", flush=True)
failed = []
with ThreadPoolExecutor(max_workers=workers) as pool:
    jobs = {pool.submit(run, task): ".".join(task) for task in tasks}
    for job in as_completed(jobs):
        name = jobs[job]
        result, elapsed = job.result()
        if result.returncode:
            failed.append(name)
        print(f"[java-ci] {name}: {elapsed:.3f} s (exit {result.returncode})", flush=True)
        print(result.stdout, end="", flush=True)

print(f"[java-ci] test wall time: {monotonic() - started:.3f} s")
if failed:
    sys.exit("Failed: " + ", ".join(failed))
