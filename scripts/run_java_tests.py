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
shard_count = int(os.environ.get("JAVA_TEST_SHARD_COUNT", "1"))
shard_index = int(os.environ.get("JAVA_TEST_SHARD_INDEX", "0"))
if workers < 1 or shard_count < 1 or not 0 <= shard_index < shard_count:
    sys.exit("Invalid Java worker count or shard configuration")
java = ["java", "-ea"]
# HotSpot normally interprets methods that exceed its JIT size limit.
# C1 compiles the large classifier quickly in short-lived correctness tests.
# Keep throughput/latency benchmarks and other checks on the default JVM.
fast_checks = {"SageSceneCheck", "NightLanternCheck", "PortraitPaletteCheck", "ForestMistCheck", "SpectralGoldCheck", "CoolLowKeyCheck", "MutedNeutralCheck", "LuminousGoldCheck", "LowKeyVioletCheck", "PastelRoseCheck", "CoolSpectralCheck", "WarmGoldCheck", "MagentaNightCheck", "MutedMaterialCheck", "MaterialLightCheck", "CyanSkyCityCheck", "WarmGoldEnsembleCheck"}
fast_flags = ["-XX:-DontCompileHugeMethods", "-XX:TieredStopAtLevel=1"]
if os.environ.get("JAVA_TEST_FAST_CLASSIFY", "1") == "0":
    fast_flags = []
elif subprocess.run(java + fast_flags + ["-version"], capture_output=True).returncode:
    print("[java-ci] JVM does not support fast classifier flags; using defaults", flush=True)
    fast_flags = []
classpath_args = ["-cp", classpath]
tests = [Path(path).stem for path in files]
sage = "SageSceneCheck"
groups = subprocess.check_output(java + classpath_args + [package + "." + sage, "--list"], text=True).split()
if not groups or len(groups) != len(set(groups)):
    sys.exit("Invalid scene test groups")

# Start the expensive checks first so shorter checks fill idle slots.
tests.remove(sage)
tests.remove("NightLanternCheck")
tasks = [("NightLanternCheck",)] + [(sage, group) for group in reversed(groups)]
tasks.extend((name,) for name in tests)

# Historical task durations, rounded to seconds from PR #147.
# Start long tasks first; new checks receive a modest default.
historical = {
    "SageSceneCheck.amberCharcoalChecks": 211,
    "SageSceneCheck.oliveCharcoalChecks": 187,
    "NightLanternCheck": 166,
    "SageSceneCheck.firelightFamilyChecks": 158,
    "SageSceneCheck.sceneChecks": 155,
    "SageSceneCheck.lavenderFamilyChecks": 155,
    "PortraitPaletteCheck": 97,
    "ForestMistCheck": 48,
    "SpectralGoldCheck": 48,
    "CoolLowKeyCheck": 48,
    "MutedNeutralCheck": 48,
    "LuminousGoldCheck": 48,
    "LowKeyVioletCheck": 48,
    "PastelRoseCheck": 48,
    "CoolSpectralCheck": 48,
    "WarmGoldCheck": 48,
    "MagentaNightCheck": 48,
    "MutedMaterialCheck": 48,
    "MaterialLightCheck": 48,
    "CyanSkyCityCheck": 48,
    "WarmGoldEnsembleCheck": 48,
    "HybridParallelCheck": 12,
    "SageSceneCheck.starFamilyChecks": 78,
    "PastelGamutCheck": 24,
    "NeonGamutCheck": 19,
    "RegionalCheck": 17,
    "RegionalRampCheck": 16,
    "SpectraLooksCheck": 16,
    "SageSceneCheck.warmPortraitChecks": 12,
    "SageSceneCheck.sageFamilyChecks": 12,
    "SerpentineCheck": 12,
    "SkipperHybridCheck": 11,
    "MutedDaylightCheck": 10,
    "PerformanceCheck": 10,
    "SkipperTextureCheck": 10,
    "AllTablesCheck": 9,
    "InkCoverageCheck": 9,
    "GeometryCheck": 8,
    "NeutralShadowCheck": 7,
    "AutoScoreMemoCheck": 6,
    "DualNeonCheck": 6,
    "AnimeRegionalCheck": 5,
    "DiffusedLightCheck": 5,
    "PrintCheck": 5,
    "SkipperCheck": 5,
    "RenderingBench": 4,
    "CalibrationV2Check": 4,
    "DeferredTableCheck": 4,
    "FinderCheck": 4,
    "PrismCheck": 4,
}

# Measured with compiled classifiers and optimized fixtures (PR #148).
fast_historical = {
    "SageSceneCheck.sceneChecks": 19,
    "PortraitPaletteCheck": 17,
    "ForestMistCheck": 5,
    "SpectralGoldCheck": 5,
    "CoolLowKeyCheck": 5,
    "MutedNeutralCheck": 5,
    "LuminousGoldCheck": 5,
    "LowKeyVioletCheck": 5,
    "PastelRoseCheck": 5,
    "CoolSpectralCheck": 5,
    "WarmGoldCheck": 5,
    "MagentaNightCheck": 5,
    "HybridParallelCheck": 12,
    "SageSceneCheck.amberCharcoalChecks": 16,
    "NightLanternCheck": 16,
    "SpectraLooksCheck": 16,
    "SageSceneCheck.oliveCharcoalChecks": 15,
    "PastelGamutCheck": 14,
    "SageSceneCheck.firelightFamilyChecks": 13,
    "SageSceneCheck.lavenderFamilyChecks": 12,
    "NeonGamutCheck": 10,
    "RegionalRampCheck": 9,
    "RegionalCheck": 9,
    "PerformanceCheck": 8,
    "SerpentineCheck": 8,
    "AllTablesCheck": 7,
    "MutedDaylightCheck": 7,
    "SkipperTextureCheck": 7,
    "SageSceneCheck.starFamilyChecks": 6,
    "SkipperHybridCheck": 6,
    "NeutralShadowCheck": 5,
    "InkCoverageCheck": 5,
    "AutoScoreMemoCheck": 5,
    "DualNeonCheck": 4,
    "GeometryCheck": 4,
    "AnimeRegionalCheck": 4,
    "DiffusedLightCheck": 4,
    "PrintCheck": 4,
    "SkipperCheck": 4,
    "CalibrationV2Check": 4,
    "DeferredTableCheck": 4,
    "SageSceneCheck.sageFamilyChecks": 3,
    "RenderingBench": 3,
    "CameraLuminanceCheck": 3,
    "ExtraCheck": 3,
    "OrderedCheck": 3,
}

def cost(task):
    weights = fast_historical if fast_flags or shard_count > 1 else historical
    return weights.get(".".join(task), 5)

# Deterministic longest-processing-time partition. Each shard independently
# discovers the same complete task list and uses the same weights and ties.
tasks.sort(key=lambda task: (-cost(task), task))
if len(set(tasks)) != len(tasks):
    sys.exit("Duplicate Java test tasks")
partitions = [[] for _ in range(shard_count)]
loads = [0] * shard_count
for task in tasks:
    index = min(range(shard_count), key=lambda i: (loads[i], i))
    partitions[index].append(task)
    loads[index] += cost(task)
total_tasks = len(tasks)
tasks = partitions[shard_index]
print(f"[java-ci] shard {shard_index + 1}/{shard_count}: {len(tasks)}/{total_tasks} tasks "
      f"(estimated totals: {loads})", flush=True)


def run(task):
    start = monotonic()
    flags = fast_flags if task[0] in fast_checks else []
    result = subprocess.run(java + flags + classpath_args + [package + "." + task[0], *task[1:]],
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    return result, monotonic() - start


print(f"[java-ci] classifier JVM flags: {fast_flags or 'default'}", flush=True)
print(f"[java-ci] {len(files)} tests, {len(tasks)} tasks, {workers} workers", flush=True)
failed = []
timings = []
with ThreadPoolExecutor(max_workers=workers) as pool:
    jobs = {pool.submit(run, task): ".".join(task) for task in tasks}
    for job in as_completed(jobs):
        name = jobs[job]
        result, elapsed = job.result()
        timings.append((name, elapsed, result.returncode))
        if result.returncode:
            failed.append(name)
        print(f"[java-ci] {name}: {elapsed:.3f} s (exit {result.returncode})", flush=True)
        print(result.stdout, end="", flush=True)

elapsed = monotonic() - started
print(f"[java-ci] test wall time: {elapsed:.3f} s")
target = 100 if shard_count > 1 else 110
if elapsed > target:
    print(f"[java-ci] Performance target: test phase exceeded {target} seconds", flush=True)
summary_path = os.environ.get("GITHUB_STEP_SUMMARY")
if summary_path:
    with open(summary_path, "a", encoding="utf-8") as summary:
        summary.write(f"## Java regression tests\n\n"
                      f"- {len(tasks) - len(failed)}/{len(tasks)} tasks passed "
                      f"across {len(files)} test entry points\n"
                      f"- Shard: {shard_index + 1}/{shard_count} ({len(tasks)}/{total_tasks} total tasks)\n"
                      f"- Workers: {workers}\n"
                      f"- Test phase: {elapsed:.1f}s (target: {target}s, "
                      f"{'met' if elapsed <= target else 'exceeded'})\n"
                      f"- Classifier JVM: {' '.join(fast_flags) or 'default'}\n\n"
                      "| Slowest tasks | Seconds | Status |\n|---|---:|---|\n")
        for name, seconds, status in sorted(timings, key=lambda x: -x[1])[:10]:
            summary.write(f"| {name} | {seconds:.2f} | {'failed' if status else 'passed'} |\n")
if failed:
    sys.exit("Failed: " + ", ".join(failed))
