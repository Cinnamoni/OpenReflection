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
java = ["java", "-ea"]
# HotSpot normally interprets methods that exceed its JIT size limit.
# C1 compiles the large classifier quickly in short-lived correctness tests.
# Keep throughput/latency benchmarks and other checks on the default JVM.
fast_checks = {"SageSceneCheck", "NightLanternCheck", "PortraitPaletteCheck"}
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

# Measured after enabling classifier compilation on the same source revision.
fast_historical = {
    "SageSceneCheck.amberCharcoalChecks": 46,
    "SageSceneCheck.oliveCharcoalChecks": 41,
    "SageSceneCheck.sceneChecks": 37,
    "SageSceneCheck.lavenderFamilyChecks": 37,
    "SageSceneCheck.firelightFamilyChecks": 36,
    "PortraitPaletteCheck": 28,
    "NightLanternCheck": 26,
    "PastelGamutCheck": 24,
    "SpectraLooksCheck": 22,
    "NeonGamutCheck": 21,
    "SageSceneCheck.starFamilyChecks": 18,
    "RegionalRampCheck": 15,
    "RegionalCheck": 14,
    "MutedDaylightCheck": 11,
    "PerformanceCheck": 11,
    "AllTablesCheck": 11,
    "NeutralShadowCheck": 11,
    "SkipperHybridCheck": 10,
    "SkipperTextureCheck": 10,
    "SerpentineCheck": 9,
    "InkCoverageCheck": 9,
    "SageSceneCheck.warmPortraitChecks": 9,
    "GeometryCheck": 8,
    "AutoScoreMemoCheck": 8,
    "DualNeonCheck": 8,
    "SageSceneCheck.sageFamilyChecks": 8,
    "AnimeRegionalCheck": 6,
    "DiffusedLightCheck": 6,
    "PrintCheck": 6,
    "SkipperCheck": 6,
    "RenderingBench": 5,
    "CalibrationV2Check": 5,
    "DeferredTableCheck": 5,
    "SkipperAnimeCheck": 4,
}

def cost(task):
    weights = fast_historical if fast_flags else historical
    return weights.get(".".join(task), 5)

tasks.sort(key=cost, reverse=True)


def run(task):
    start = monotonic()
    flags = fast_flags if task[0] in fast_checks else []
    result = subprocess.run(java + flags + classpath_args + [package + "." + task[0], *task[1:]],
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    return result, monotonic() - start


print(f"[java-ci] classifier JVM flags: {fast_flags or 'default'}", flush=True)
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

elapsed = monotonic() - started
print(f"[java-ci] test wall time: {elapsed:.3f} s")
if elapsed > 110:
    print("[java-ci] Performance target: test phase exceeded 110 seconds", flush=True)
if failed:
    sys.exit("Failed: " + ", ".join(failed))
