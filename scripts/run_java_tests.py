# SPDX-License-Identifier: GPL-3.0-only
"""Run balanced Java regression tasks with isolated JVMs or reviewed batches."""
from concurrent.futures import ThreadPoolExecutor, as_completed
import os
from pathlib import Path
import re
import subprocess
import sys
from time import monotonic

from java_ci import GROUPED, partition, verify_tasks, weight, ROOT, digest_file

started = monotonic()
classpath, package, *files = sys.argv[1:]
cpus = len(os.sched_getaffinity(0)) if hasattr(os, "sched_getaffinity") else (os.cpu_count() or 1)
workers = int(os.environ.get("JAVA_TEST_WORKERS", min(4, cpus)))
shard_count = int(os.environ.get("JAVA_TEST_SHARD_COUNT", "1"))
shard_index = int(os.environ.get("JAVA_TEST_SHARD_INDEX", "0"))
if workers < 1 or shard_count < 1 or not 0 <= shard_index < shard_count:
    sys.exit("Invalid Java worker count or shard configuration")
java = ["java", "-ea"]
# Restrict short-lived classifier JIT options to correctness checks.
# Benchmarks and parallelism checks retain the ordinary JVM and CPU topology.
fast_checks = {"SageSceneCheck", "NightLanternCheck", "PortraitPaletteCheck", "ForestMistCheck", "SpectralGoldCheck", "CoolLowKeyCheck", "MutedNeutralCheck", "LuminousGoldCheck", "LowKeyVioletCheck", "PastelRoseCheck", "CoolSpectralCheck", "WarmGoldCheck", "MagentaNightCheck", "MutedMaterialCheck", "MaterialLightCheck", "CyanSkyCityCheck", "WarmGoldEnsembleCheck", "CoolBlueTonalRangeCheck", "VividWarmCheck", "HighKeyMixedCheck", "SharedPortraitPaletteCheck", "AutumnMixedMaterialCheck", "ComplementaryLightCheck", "ComplementaryDaylightCheck", "WarmOliveSkyCheck", "PaleBlueRedMaterialCheck", "PalePaperWarmInkCheck", "MutedWarmBuiltMaterialCheck", "CoolVioletGreenDaylightCheck", "VioletMaterialCrimsonCheck", "NightIlluminationCheck", "PastelWarmMaterialCheck", "BrightCyanMaterialCheck", "ShadedRoseMaterialCheck", "BrightCoastalLightCheck", "MixedWarmCoolShadowCheck", "ForestMistHueCheck", "IdealToneCheck"}
base_flags = ["-XX:-DontCompileHugeMethods", "-XX:TieredStopAtLevel=1"]
compact_flags = ["-XX:CICompilerCount=1", "-XX:+UseSerialGC"]
fast_flags = base_flags[:]
if os.environ.get("JAVA_TEST_FAST_CLASSIFY", "1") == "0":
    fast_flags = []
elif os.environ.get("JAVA_TEST_JVM_PROFILE", "compact") == "compact":
    fast_flags += compact_flags
if fast_flags and subprocess.run(java + fast_flags + ["-version"], capture_output=True).returncode:
    fast_flags = base_flags[:]
    if subprocess.run(java + fast_flags + ["-version"], capture_output=True).returncode:
        fast_flags = []
    print("[java-ci] Unsupported JVM profile; using supported fallback", flush=True)

classpath_args = ["-cp", classpath]
tests = [Path(path).stem for path in files]
tasks = []
for name in tests:
    if name in GROUPED:
        groups = subprocess.check_output(java + classpath_args + [package + "." + name, "--list"], text=True).split()
        if not groups or len(groups) != len(set(groups)):
            sys.exit("Invalid Java test groups: " + name)
        tasks.extend((name, group) for group in groups)
    else:
        tasks.append((name,))
verify_tasks(tasks)

# For explicit slow-classifier diagnostics keep the old weights for unsplit
# tasks. The normal CI path uses the newly measured split-task timings.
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
    "CoolBlueTonalRangeCheck": 48,
    "VividWarmCheck": 48,
    "HighKeyMixedCheck": 48,
    "SharedPortraitPaletteCheck": 70,
    "AutumnMixedMaterialCheck": 48,
    "ComplementaryLightCheck": 70,
    "ComplementaryDaylightCheck": 48,
    "WarmOliveSkyCheck": 48,
    "PaleBlueRedMaterialCheck": 48,
    "PalePaperWarmInkCheck": 48,
    "MutedWarmBuiltMaterialCheck": 48,
    "CoolVioletGreenDaylightCheck": 48,
    "VioletMaterialCrimsonCheck": 64,
    "NightIlluminationCheck": 80,
    "PastelWarmMaterialCheck": 64,
    "BrightCyanMaterialCheck": 64,
    "ShadedRoseMaterialCheck": 64,
    "BrightCoastalLightCheck": 64,
    "MixedWarmCoolShadowCheck": 64,
    "ForestMistHueCheck": 64,
    "IdealToneCheck": 12,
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

def cost(task):
    name = ".".join(task)
    if not fast_flags:
        return historical.get(name, weight(name))
    return weight(name)

partitions, loads = partition(tasks, shard_count, cost)
total_tasks = len(tasks)
tasks = partitions[shard_index]
print(f"[java-ci] shard {shard_index + 1}/{shard_count}: {len(tasks)}/{total_tasks} tasks "
      f"(estimated totals: {[round(n, 1) for n in loads]})", flush=True)

# Only reviewed, deterministic and non-performance-sensitive checks can share
# JVM startup. Every invocation gets a fresh isolated application class loader.
# New checks default to a separate process, with the same weighted scheduler.
BATCH_CHECKS = {
    "Check": "cdc005e8778bc8e9e3e4b4e67aa917be3502cfd6b53ece0783d4c811cc7562fe",
    "DawnCheck": "e4789a83dc599a739290cc5f0dacf3a9483c0ee59d9ccb0df242392e45cb64c8",
    "EditorPreviewCheck": "b4e35ea1ba19a178b0881009848e26b70a4db8478dee44c4c80d4bc096e231f6",
    "InfoCheck": "ba5e195f16ace9a65cd6444994b5a61d0660866be27fa7b6ef2b1d35ef757769",
    "InitCheck": "44c4f3391ff56073c32332159b4058000fc03c9ba656c16def89c170db4cfe86",
    "OpenCheck": "c9dfd917abd9144854dc5f9e347ce473eaaa30540b4f6cb9ad45d84b68ed7339",
    "PerceptualCheck": "a1636a649369b75a55ee037b294a909804aee3f42ff899856ed57a51fe470cda",
    "ProbeCheck": "8ade327c154e4377e740b923a915acef09f15a5c9f151517bf0d244cddb2e480",
    "ProgressCheck": "e3f76342146a3b4f4b068830d7ba3065a1d72e5ec0a4a801ad390f09a14b12cd",
    "ReplyCheck": "643c747d93ec53878d0f5487678d29091e78b40d7ffa24614416ae5c4dc6ecbc",
    "SceneFixtureCheck": "f0a134c3a2acd64329c47205bda661b4e4b03522e5f227ec61ef5fecadc18477",
    "UpdatePolicyCheck": "bfacd679eb715e73b382f63bf77dd9ae9058dca1dab6075f2e665c5e4f563107",
    "UploadSessionCheck": "3442d7494af7d847c008059fe2d02b6f1666059dbdd33ee4cd58c3eaa9b33a5f",
    "VisionCheck": "d1e6634d9a51df091dd58c3cac35677be1826e547f47c1e9dc03e4c2273e7cb7",
    "WireCheck": "0c6b5418889b66a5ee757c20c642101decce40007de24fd92c6567fb7b674ba3"
}
batch_enabled = workers > 1 and os.environ.get("JAVA_TEST_BATCH", "1") != "0"
jobs = []
light = []
for task in tasks:
    if batch_enabled and len(task) == 1 and task[0] in BATCH_CHECKS and digest_file(ROOT / 'tests' / (task[0] + '.java')) == BATCH_CHECKS[task[0]]:
        light.append(task)
    else:
        jobs.append([task])
for i in range(0, len(light), 4):
    jobs.append(light[i:i + 4])
jobs.sort(key=lambda group: (-sum(cost(task) for task in group), group))

def run(group):
    start = monotonic()
    if len(group) == 1:
        task = group[0]
        flags = fast_flags if task[0] in fast_checks else []
        result = subprocess.run(java + flags + classpath_args + [package + "." + task[0], *task[1:]],
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        return [(".".join(task), monotonic() - start, result.returncode)], result.stdout
    # A batch cannot hide a missing result or an abnormal JVM exit. All members
    # must emit their own result; no failure is retried or suppressed.
    expected = {package + "." + task[0]: task[0] for task in group}
    try:
        result = subprocess.run(java + classpath_args + [package + ".JavaCheckBatch", *expected],
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=90)
    except subprocess.TimeoutExpired:
        return [(name, monotonic() - start, 1) for name in expected.values()], "Batch timed out\n"
    matches = re.findall(r"(?m)^\[java-ci-batch\] (\S+) ([\d.]+) ([01])\s*$", result.stdout)
    actual = {name: (float(seconds), int(status)) for name, seconds, status in matches}
    if (len(matches) != len(actual) or set(actual) != set(expected)
            or bool(result.returncode) != any(status for _, status in actual.values())):
        return [(name, monotonic() - start, 1) for name in expected.values()], result.stdout + "\nIncomplete or invalid batch results\n"
    return [(expected[name], seconds, status) for name, (seconds, status) in actual.items()], result.stdout

print(f"[java-ci] classifier JVM flags: {fast_flags or 'default'}", flush=True)
print(f"[java-ci] {len(files)} tests, {len(tasks)} tasks, {workers} workers, {len(jobs)} JVM processes", flush=True)
failed = []
timings = []
with ThreadPoolExecutor(max_workers=workers) as pool:
    futures = {pool.submit(run, group): group for group in jobs}
    for future in as_completed(futures):
        results, output = future.result()
        for name, elapsed, status in results:
            timings.append((name, elapsed, status))
            if status:
                failed.append(name)
            print(f"[java-ci] {name}: {elapsed:.3f} s (exit {status})", flush=True)
        print(output, end="", flush=True)

if sorted(name for name, _, _ in timings) != sorted(".".join(task) for task in tasks):
    sys.exit("Java task results do not exactly match the assigned partition")
elapsed = monotonic() - started
print(f"[java-ci] test wall time: {elapsed:.3f} s")
summary_path = os.environ.get("GITHUB_STEP_SUMMARY")
if summary_path:
    with open(summary_path, "a", encoding="utf-8") as summary:
        summary.write(f"## Java regression tests\n\n"
                      f"- {len(tasks) - len(failed)}/{len(tasks)} tasks passed "
                      f"across {len(files)} test entry points\n"
                      f"- Shard: {shard_index + 1}/{shard_count} ({len(tasks)}/{total_tasks} total tasks)\n"
                      f"- Workers: {workers}; JVM processes: {len(jobs)}\n"
                      f"- Test phase: {elapsed:.2f}s\n"
                      f"- Classifier JVM: {' '.join(fast_flags) or 'default'}\n\n"
                      "| Slowest tasks | Seconds | Status |\n|---|---:|---|\n")
        for name, seconds, status in sorted(timings, key=lambda x: -x[1])[:10]:
            summary.write(f"| {name} | {seconds:.2f} | {'failed' if status else 'passed'} |\n")
if failed:
    sys.exit("Failed: " + ", ".join(failed))
