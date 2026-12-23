# SPDX-License-Identifier: GPL-3.0-only
"""Run independent Java checks in bounded, isolated JVMs. JAVA_TEST_WORKERS=1 for serial debugging."""
from concurrent.futures import ThreadPoolExecutor, as_completed
import os
from pathlib import Path
import subprocess
import sys
from time import monotonic
from java_regression_manifest import BASELINE_TASKS, SPLIT_TASKS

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
fast_checks = {"SageSceneCheck", "NightLanternCheck", "PortraitPaletteCheck", "ForestMistCheck", "SpectralGoldCheck", "CoolLowKeyCheck", "MutedNeutralCheck", "LuminousGoldCheck", "LowKeyVioletCheck", "PastelRoseCheck", "CoolSpectralCheck", "WarmGoldCheck", "MagentaNightCheck", "MutedMaterialCheck", "MaterialLightCheck", "CyanSkyCityCheck"}
fast_flags = ["-XX:-DontCompileHugeMethods", "-XX:TieredStopAtLevel=1"]
if os.environ.get("JAVA_TEST_FAST_CLASSIFY", "1") == "0":
    fast_flags = []
elif subprocess.run(java + fast_flags + ["-version"], capture_output=True).returncode:
    print("[java-ci] JVM does not support fast classifier flags; using defaults", flush=True)
    fast_flags = []
classpath_args = ["-cp", classpath]
tests = [Path(path).stem for path in files]
# Grouped checks expose their independent cases; other checks keep a single task.
grouped = {"SageSceneCheck", "SpectraLooksCheck", "RegionalRampCheck"}
tasks = []
for name in tests:
    if name in grouped:
        groups = subprocess.check_output(java + classpath_args + [package + "." + name, "--list"], text=True).split()
        if not groups or len(groups) != len(set(groups)):
            sys.exit("Invalid Java test groups: " + name)
        tasks.extend((name, group) for group in groups)
    else:
        tasks.append((name,))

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

# Measured on main run 51426697918, with four workers per runner.
fast_historical = {
    "AllTablesCheck": 7.8,
    "AnimeRegionalCheck": 4.1,
    "AutoArtifactsCheck": 0.3,
    "AutoScoreMemoCheck": 5.5,
    "CalibrationCheck": 1,
    "CalibrationV2Check": 3,
    "CameraLuminanceCheck": 2.8,
    "CameraLutCheck": 1.3,
    "Check": 0.2,
    "CoolLowKeyCheck": 5.2,
    "CoolSpectralCheck": 6,
    "CyanSkyCityCheck": 5,
    "DawnCheck": 0.2,
    "DeferredTableCheck": 3,
    "DerivativeTableCheck": 0.7,
    "DiffusedLightCheck": 2.4,
    "DualNeonCheck": 3.1,
    "EditorPreviewCheck": 0.5,
    "ExperimentalDitherCheck": 1.4,
    "ExtraCheck": 1.7,
    "FinderCheck": 2.2,
    "ForestMistCheck": 5.3,
    "GeometryCheck": 4.7,
    "HybridParallelCheck": 9.4,
    "InfoCheck": 0.3,
    "InitCheck": 0.2,
    "InkCoverageCheck": 4.7,
    "InkThreeCheck": 0.4,
    "InstalledTableCheck": 1.2,
    "LaunchAnimationGateCheck": 0.2,
    "LocalCheck": 0.8,
    "LowKeyVioletCheck": 7.2,
    "LuminousGoldCheck": 6.1,
    "MagentaNightCheck": 5.8,
    "MaterialLightCheck": 6.1,
    "MutedDaylightCheck": 4.5,
    "MutedMaterialCheck": 6,
    "MutedNeutralCheck": 6,
    "NeonGamutCheck": 6.7,
    "NeutralShadowCheck": 2.9,
    "NightLanternCheck": 11.1,
    "OnceCheck": 1.5,
    "OpenCheck": 0.2,
    "OrderedCheck": 3.1,
    "PanelCheck": 0.8,
    "PastelGamutCheck": 11,
    "PastelRoseCheck": 7.3,
    "PerceptualCheck": 0.2,
    "PerformanceCheck": 9.6,
    "PhotoCheck": 0.5,
    "PixelCheck": 0.9,
    "PortraitPaletteCheck": 11.9,
    "PreviewMemoCheck": 1.4,
    "PreviewSchedulerCheck": 0.2,
    "PrintCheck": 3.7,
    "PrismCheck": 2.5,
    "ProbeCheck": 0.2,
    "ProgressCheck": 0.2,
    "ProjectIndexCheck": 0.8,
    "RegionalCheck": 10.4,
    "RegionalMixtureCheck": 0.9,
    "RegionalRampCheck": 13.1,
    "RenderingBench": 2.3,
    "ReplyCheck": 0.2,
    "ReviewShareFileCheck": 0.3,
    "SageSceneCheck.amberCharcoalChecks": 9.5,
    "SageSceneCheck.firelightFamilyChecks": 7.9,
    "SageSceneCheck.lavenderFamilyChecks": 7.6,
    "SageSceneCheck.oliveCharcoalChecks": 9.5,
    "SageSceneCheck.sageFamilyChecks": 2.5,
    "SageSceneCheck.sceneChecks": 16.2,
    "SageSceneCheck.starFamilyChecks": 5,
    "SageSceneCheck.warmPortraitChecks": 2.1,
    "SaturationCheck": 2.2,
    "SavedPanelPreviewCheck": 0.5,
    "SavedThumbnailQueueCheck": 0.2,
    "SceneFixtureCheck": 0.3,
    "ScreenCheck": 1.5,
    "SerpentineCheck": 7.9,
    "SkipperAnimeCheck": 1.8,
    "SkipperCheck": 3.9,
    "SkipperHybridCheck": 4.2,
    "SkipperTextureCheck": 7.1,
    "SmartImageCheck": 1.7,
    "SmoothCheck": 0.6,
    "SpectralGoldCheck": 6.1,
    "SpectraLooksCheck": 17.7,
    "SpeedCheck": 0.3,
    "TapCheck": 0.2,
    "UpdatePolicyCheck": 0.2,
    "UploadSessionCheck": 0.3,
    "VisionCheck": 0.2,
    "WarmGoldCheck": 5.7,
    "WireCheck": 0.6,
    "SageSceneCheck.lavenderFamilyChecksSmall": 3.8,
    "SageSceneCheck.lavenderFamilyChecksLarge": 3.8,
    "SageSceneCheck.firelightFamilyChecksSmall": 4,
    "SageSceneCheck.firelightFamilyChecksLarge": 4,
    "SageSceneCheck.oliveCharcoalChecksSmall": 4.7,
    "SageSceneCheck.oliveCharcoalChecksLarge": 4.7,
    "SageSceneCheck.amberCharcoalChecksSmall": 4.8,
    "SageSceneCheck.amberCharcoalChecksLarge": 4.8,
    "SageSceneCheck.sceneClassificationSmall": 5,
    "SageSceneCheck.sceneClassificationLarge": 5,
    "SageSceneCheck.sceneRenderChecks": 7,
    "SpectraLooksCheck.metadataChecks": 3.5,
    "SpectraLooksCheck.render0": 3.5,
    "SpectraLooksCheck.render1": 3.5,
    "SpectraLooksCheck.render2": 3.5,
    "SpectraLooksCheck.render3": 3.5,
    "RegionalRampCheck.shade40186a": 3.3,
    "RegionalRampCheck.shade15435d": 3.3,
    "RegionalRampCheck.shade753045": 3.3,
    "RegionalRampCheck.shade996adc": 3.3
}

def cost(task):
    weights = fast_historical if fast_flags or shard_count > 1 else historical
    return weights.get(".".join(task), 5)

# Deterministic longest-processing-time partition. Each shard independently
# discovers the same complete task list and uses the same weights and ties.
tasks.sort(key=lambda task: (-cost(task), task))
if len(set(tasks)) != len(tasks):
    sys.exit("Duplicate Java test tasks")
required = {part for name in BASELINE_TASKS for part in SPLIT_TASKS.get(name, [name])}
missing = required - {".".join(task) for task in tasks}
if missing:
    sys.exit("Missing original Java regression tasks: " + ", ".join(sorted(missing)))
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
