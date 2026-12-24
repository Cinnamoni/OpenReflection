# SPDX-License-Identifier: GPL-3.0-only
"""Discover, plan, and verify Java CI work and exact-source class caches."""
import argparse
import hashlib
import json
import math
import os
from pathlib import Path
from functools import lru_cache
import re
import shutil
import subprocess

from java_regression_manifest import BASELINE_TASKS, SPLIT_TASKS

ROOT = Path(__file__).resolve().parents[1]
# Existing legacy exemptions from test-java.sh. All new *Check.java files run.
UNREGISTERED = set([
    "AdvancedCheck",
    "CartoonCheck",
    "ChoiceOrderCheck",
    "DefaultCheck",
    "EditorTabsCheck",
    "FullCheck",
    "GuideCheck",
    "KuwaharaCheck",
    "LabCheck",
    "LookCheck",
    "NightCheck",
    "OrchidCheck",
    "OrchidVioletCheck",
    "PaperCheck",
    "PickerCheck",
    "PreviewCheck",
    "ProfileCheck",
    "PureCheck",
    "QualityCheck",
    "ReaderCheck",
    "RecoveryCheck",
    "RenderCheck",
    "ResetCheck",
    "SceneCheck",
    "SpectraRangeCheck",
    "StateCheck",
    "StudioCheck",
    "StudioNavCheck",
    "TetrahedralCheck",
    "TextureCheck",
    "UltraCheck",
    "VividCheck"
])
MAX_SLOTS = 24
MIN_SHARDS = 4
TARGET_WEIGHT = 55
GROUPED = {name.split('.')[0] for name in BASELINE_TASKS if '.' in name}
GROUPED.update(name.split('.')[0] for name in SPLIT_TASKS)

# Measured on PR run 51428371477, four workers per shard.
WEIGHTS = {
    "AllTablesCheck": 7.26,
    "AnimeRegionalCheck": 5.77,
    "AutoArtifactsCheck": 0.29,
    "AutoScoreMemoCheck": 4.85,
    "CalibrationCheck": 1.96,
    "CalibrationV2Check": 3.73,
    "CameraLuminanceCheck": 2.21,
    "CameraLutCheck": 1.49,
    "Check": 0.15,
    "CoolLowKeyCheck": 8.26,
    "CoolSpectralCheck": 8.3,
    "CyanSkyCityCheck": 7.84,
    "DawnCheck": 0.25,
    "DeferredTableCheck": 4.35,
    "DerivativeTableCheck": 1.06,
    "DiffusedLightCheck": 3.95,
    "DualNeonCheck": 3.27,
    "EditorPreviewCheck": 0.63,
    "ExperimentalDitherCheck": 2.29,
    "ExtraCheck": 2.79,
    "FinderCheck": 2.99,
    "ForestMistCheck": 6.55,
    "GeometryCheck": 4.54,
    "HybridParallelCheck": 15.16,
    "InfoCheck": 0.32,
    "InitCheck": 0.15,
    "InkCoverageCheck": 7.17,
    "InkThreeCheck": 0.51,
    "InstalledTableCheck": 1.43,
    "LaunchAnimationGateCheck": 0.15,
    "LocalCheck": 1.37,
    "LowKeyVioletCheck": 10.58,
    "LuminousGoldCheck": 9.01,
    "MagentaNightCheck": 9.94,
    "MaterialLightCheck": 6.56,
    "MutedDaylightCheck": 4.91,
    "MutedMaterialCheck": 8.65,
    "MutedNeutralCheck": 5.96,
    "NeonGamutCheck": 8.12,
    "NeutralShadowCheck": 3.29,
    "NightLanternCheck": 14.35,
    "OnceCheck": 2.68,
    "OpenCheck": 0.18,
    "OrderedCheck": 3.08,
    "PanelCheck": 1.75,
    "PastelGamutCheck": 13.23,
    "PastelRoseCheck": 9.32,
    "PerceptualCheck": 0.15,
    "PerformanceCheck": 9.93,
    "PhotoCheck": 1.02,
    "PixelCheck": 1.7,
    "PortraitPaletteCheck": 13.5,
    "PreviewMemoCheck": 1.96,
    "PreviewSchedulerCheck": 0.17,
    "PrintCheck": 4.46,
    "PrismCheck": 3.03,
    "ProbeCheck": 0.15,
    "ProgressCheck": 0.15,
    "ProjectIndexCheck": 1,
    "RegionalCheck": 11.63,
    "RegionalMixtureCheck": 1.6,
    "RegionalRampCheck.shade15435d": 4.51,
    "RegionalRampCheck.shade40186a": 5.01,
    "RegionalRampCheck.shade753045": 4.78,
    "RegionalRampCheck.shade996adc": 4.5,
    "RenderingBench": 3.48,
    "ReplyCheck": 0.15,
    "ReviewShareFileCheck": 0.16,
    "SageSceneCheck.amberCharcoalChecksLarge": 4.45,
    "SageSceneCheck.amberCharcoalChecksSmall": 12.34,
    "SageSceneCheck.firelightFamilyChecksLarge": 3.94,
    "SageSceneCheck.firelightFamilyChecksSmall": 7.69,
    "SageSceneCheck.lavenderFamilyChecksLarge": 3.95,
    "SageSceneCheck.lavenderFamilyChecksSmall": 8.5,
    "SageSceneCheck.oliveCharcoalChecksLarge": 4.63,
    "SageSceneCheck.oliveCharcoalChecksSmall": 11.67,
    "SageSceneCheck.sageFamilyChecks": 4.06,
    "SageSceneCheck.sceneClassificationLarge": 2.05,
    "SageSceneCheck.sceneClassificationSmall": 3.15,
    "SageSceneCheck.sceneRenderChecks": 18.36,
    "SageSceneCheck.starFamilyChecks": 7,
    "SageSceneCheck.warmPortraitChecks": 2.67,
    "SaturationCheck": 1.69,
    "SavedPanelPreviewCheck": 0.67,
    "SavedThumbnailQueueCheck": 0.15,
    "SceneFixtureCheck": 0.39,
    "ScreenCheck": 1.86,
    "SerpentineCheck": 8.82,
    "SkipperAnimeCheck": 3.47,
    "SkipperCheck": 4.04,
    "SkipperHybridCheck": 4.88,
    "SkipperTextureCheck": 6.63,
    "SmartImageCheck": 2.58,
    "SmoothCheck": 1.2,
    "SpectralGoldCheck": 10.65,
    "SpectraLooksCheck.metadataChecks": 1.85,
    "SpectraLooksCheck.render0": 7.06,
    "SpectraLooksCheck.render1": 9.82,
    "SpectraLooksCheck.render2": 11.14,
    "SpectraLooksCheck.render3": 7.98,
    "SpeedCheck": 0.31,
    "TapCheck": 0.15,
    "UpdatePolicyCheck": 0.15,
    "UploadSessionCheck": 0.3,
    "VisionCheck": 0.15,
    "WarmGoldCheck": 8.21,
    "WireCheck": 0.8
}

# Source lengths at the measured baseline, to account for growth in existing checks.
SOURCE_SIZES = {
    "PortraitPaletteCheck": 4409,
    "SageSceneCheck": 47415,
    "RegionalRampCheck": 2739,
    "RenderingBench": 2810,
    "LocalCheck": 1443,
    "PixelCheck": 1672,
    "DerivativeTableCheck": 5013,
    "SpeedCheck": 941,
    "InitCheck": 938,
    "SpectraLooksCheck": 3391,
    "PreviewSchedulerCheck": 3644,
    "SavedThumbnailQueueCheck": 5003,
    "SavedPanelPreviewCheck": 4654,
    "PerformanceCheck": 7981,
    "EditorPreviewCheck": 3206,
    "ProjectIndexCheck": 4505,
    "InkThreeCheck": 2461,
    "Check": 772,
    "ProbeCheck": 646,
    "LaunchAnimationGateCheck": 1247,
    "TapCheck": 936,
    "ReviewShareFileCheck": 1928,
    "RegionalMixtureCheck": 3439,
    "SmoothCheck": 2729,
    "SceneFixtureCheck": 976,
    "PhotoCheck": 1136,
    "PerceptualCheck": 534,
    "DawnCheck": 1297,
    "VisionCheck": 391,
    "ReplyCheck": 781,
    "NightLanternCheck": 3663,
    "WireCheck": 2276,
    "AutoArtifactsCheck": 2140,
    "InfoCheck": 1091,
    "OpenCheck": 1021,
    "ProgressCheck": 841,
    "UploadSessionCheck": 2633,
    "PanelCheck": 3348,
    "UpdatePolicyCheck": 3286,
    "LuminousGoldCheck": 2017,
    "ForestMistCheck": 1965,
    "SkipperTextureCheck": 5758,
    "SkipperHybridCheck": 12857,
    "SaturationCheck": 1765,
    "WarmGoldCheck": 1851,
    "MutedDaylightCheck": 4524,
    "AnimeRegionalCheck": 1868,
    "LowKeyVioletCheck": 1949,
    "SpectralGoldCheck": 2032,
    "HybridParallelCheck": 2904,
    "OrderedCheck": 2165,
    "MagentaNightCheck": 1953,
    "DualNeonCheck": 2895,
    "DiffusedLightCheck": 4146,
    "InkCoverageCheck": 5142,
    "RegionalCheck": 16101,
    "ExperimentalDitherCheck": 2390,
    "CoolLowKeyCheck": 1840,
    "CameraLutCheck": 5152,
    "NeonGamutCheck": 5331,
    "AllTablesCheck": 2487,
    "MutedNeutralCheck": 1902,
    "NeutralShadowCheck": 4198,
    "CalibrationV2Check": 4662,
    "MaterialLightCheck": 2988,
    "OnceCheck": 1872,
    "SmartImageCheck": 9999,
    "SerpentineCheck": 4232,
    "CoolSpectralCheck": 1946,
    "MutedMaterialCheck": 2644,
    "AutoScoreMemoCheck": 4797,
    "CyanSkyCityCheck": 2738,
    "CameraLuminanceCheck": 5919,
    "PrintCheck": 3819,
    "PastelGamutCheck": 3924,
    "SkipperAnimeCheck": 6167,
    "PastelRoseCheck": 1951,
    "DeferredTableCheck": 3538,
    "GeometryCheck": 5735,
    "PrismCheck": 4857,
    "InstalledTableCheck": 7607,
    "CalibrationCheck": 1706,
    "SkipperCheck": 8798,
    "FinderCheck": 5423,
    "ScreenCheck": 1307,
    "PreviewMemoCheck": 5032,
    "ExtraCheck": 1689
}


def discover_files(root=ROOT):
    files = ['tests/RenderingBench.java']
    files.extend(p.relative_to(root).as_posix() for p in sorted((root / 'tests').glob('*Check.java'))
                 if p.stem not in UNREGISTERED)
    if not all((root / f).is_file() for f in files):
        raise ValueError('Missing Java regression entry point')
    return files


def required_tasks():
    return {group for name in BASELINE_TASKS for group in SPLIT_TASKS.get(name, [name])} | {"WarmGoldEnsembleCheck", "JavaBatchIsolationCheck", "CoolBlueTonalRangeCheck", "VividWarmCheck", "HighKeyMixedCheck", "SharedPortraitPaletteCheck", "AutumnMixedMaterialCheck", "ComplementaryLightCheck", "ComplementaryDaylightCheck", "WarmOliveSkyCheck", "PaleBlueRedMaterialCheck", "PalePaperWarmInkCheck", "MutedWarmBuiltMaterialCheck", "CoolVioletGreenDaylightCheck", "VioletMaterialCrimsonCheck", "NightIlluminationCheck", "PastelWarmMaterialCheck", "BrightCyanMaterialCheck", "ShadedRoseMaterialCheck", "BrightCoastalLightCheck", "MixedWarmCoolShadowCheck", "ForestMistHueCheck", "IdealToneCheck"}


def estimated_tasks(files):
    """Estimate group count before compilation. Actual groups are listed by Java."""
    names = {Path(f).stem for f in files}
    expected = required_tasks()
    missing = {name.split('.')[0] for name in expected} - names
    if missing:
        raise ValueError('Original Java test files missing: ' + ', '.join(sorted(missing)))
    return sorted(expected | (names - GROUPED))


def verify_tasks(tasks):
    flat = ['.'.join(task) for task in tasks]
    if len(flat) != len(set(flat)):
        raise ValueError('Duplicate Java regression task')
    missing = required_tasks() - set(flat)
    if missing:
        raise ValueError('Missing original Java regression tasks: ' + ', '.join(sorted(missing)))


@lru_cache(maxsize=None)
def weight(name, root=ROOT):
    entry = name.split('.')[0]
    path = root / 'tests' / (entry + '.java')
    source = path.read_text(encoding='utf-8') if path.is_file() else ''
    if name in WEIGHTS:
        # Keep the measured cost as a floor and increase it as the check grows.
        return WEIGHTS[name] * max(1, len(source) / SOURCE_SIZES.get(entry, max(1, len(source))))
    # New rendering checks are typically costlier than protocol/codec checks.
    calls = len(re.findall(r'\b(?:classify|raster|renderColor|prepareForRaster)\s*\(', source))
    return max(1.0, min(20.0, 1 + len(source) / 4500 + calls * .8))


def slot_matrix(value):
    slots = json.loads(value) if value else list(range(MAX_SLOTS))
    if (not isinstance(slots, list) or not slots or len(slots) > MAX_SLOTS
            or any(type(i) is not int for i in slots)
            or slots != list(range(len(slots)))):
        raise ValueError('Java slots must be contiguous JSON integers starting at zero')
    return slots


def choose_shards(weights, capacity):
    if not weights or not 1 <= capacity <= MAX_SLOTS:
        raise ValueError('Invalid Java scheduling capacity')
    return min(len(weights), capacity, max(MIN_SHARDS, math.ceil(sum(weights) / TARGET_WEIGHT)))


def partition(tasks, count, cost):
    if not 1 <= count <= len(tasks) or len(set(tasks)) != len(tasks):
        raise ValueError('Invalid partition count or duplicate Java tasks')
    shards = [[] for _ in range(count)]
    loads = [0.0] * count
    for task in sorted(tasks, key=lambda task: (-cost(task), task)):
        index = min(range(count), key=lambda i: (loads[i], i))
        shards[index].append(task)
        loads[index] += cost(task)
    return shards, loads


def digest_file(path):
    h = hashlib.sha256()
    with path.open('rb') as content:
        for block in iter(lambda: content.read(1024 * 1024), b''):
            h.update(block)
    return h.hexdigest()


def fingerprint(root=ROOT):
    """All compiler inputs plus the actual JDK compiler/module image."""
    java = Path(shutil.which('java')).resolve()
    jdk = java.parent.parent
    h = hashlib.sha256(b'openreflection-javac-cache-v1\0')
    h.update(subprocess.check_output([str(java), '-version'], stderr=subprocess.STDOUT))
    for p in (java, jdk / 'release', jdk / 'lib/modules'):
        if not p.is_file():
            raise ValueError('Could not fingerprint the actual JDK: ' + str(p))
        h.update(p.name.encode() + b'\0' + digest_file(p).encode() + b'\0')
    paths = list((root / 'tests').rglob('*.java'))
    paths += list((root / 'android/app/src/main/java').rglob('*.java'))
    paths += [root / 'scripts' / n for n in ('test-java.sh', 'java_ci.py', 'java_regression_manifest.py')]
    for path in sorted(paths):
        h.update(path.relative_to(root).as_posix().encode() + b'\0' + digest_file(path).encode() + b'\0')
    return h.hexdigest()


def class_manifest(directory):
    root = directory / 'classes'
    files = sorted(p for p in root.rglob('*') if p.is_file())
    if not files or any(p.suffix != '.class' or p.is_symlink() for p in files):
        raise ValueError('Invalid or empty Java class output')
    return {p.relative_to(root).as_posix(): digest_file(p) for p in files}


def cache_valid(directory, key):
    try:
        return ((directory / 'fingerprint').read_text().strip() == key
                and json.loads((directory / 'classes-manifest').read_text()) == class_manifest(directory))
    except (OSError, ValueError):
        return False


def write_cache(directory, key):
    (directory / 'classes-manifest').write_text(json.dumps(class_manifest(directory), sort_keys=True))
    (directory / 'fingerprint').write_text(key + '\n')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_mutually_exclusive_group(required=True)
    modes.add_argument('--files', action='store_true')
    modes.add_argument('--plan', action='store_true')
    modes.add_argument('--fingerprint', action='store_true')
    modes.add_argument('--check-cache', type=Path)
    modes.add_argument('--write-cache', type=Path)
    parser.add_argument('--slot', type=int)
    parser.add_argument('--key')
    args = parser.parse_args()
    if args.files:
        print('\n'.join(discover_files()))
    elif args.plan:
        slots = slot_matrix(os.environ.get('JAVA_TEST_SLOTS'))
        if args.slot is not None and args.slot not in slots:
            parser.error('Java slot outside configured capacity')
        tasks = estimated_tasks(discover_files())
        count = choose_shards([weight(t) for t in tasks], len(slots))
        print(f'{len(tasks)} estimated tasks, {count}/{len(slots)} active Java slots')
        if os.environ.get('GITHUB_OUTPUT'):
            with open(os.environ['GITHUB_OUTPUT'], 'a', encoding='utf-8') as output:
                output.write(f'count={count}\nactive={str(args.slot is None or args.slot < count).lower()}\n')
    elif args.fingerprint:
        print(fingerprint())
    else:
        if not args.key:
            parser.error('Cache validation requires the compiler fingerprint')
        if args.check_cache:
            return int(not cache_valid(args.check_cache, args.key))
        write_cache(args.write_cache, args.key)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
