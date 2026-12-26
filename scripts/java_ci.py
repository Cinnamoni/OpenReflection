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

# Median task seconds from main runs 51883556568, 51881504077, 51879359994.
WEIGHTS = {
    # Added in main run 51884465035; also timed in PR run 51884928265.
    "IdealWarmArmorProofCheck": 24.06,
    "AllTablesCheck": 10.56,
    "AnimeRegionalCheck": 3.08,
    "AutoArtifactsCheck": 0.25,
    "AutoScoreMemoCheck": 3.93,
    "AutumnMixedMaterialCheck": 8.07,
    "BrightCoastalLightCheck": 12.86,
    "BrightCyanMaterialCheck": 6.95,
    "CalibrationCheck": 0.77,
    "CalibrationV2Check": 3.38,
    "CameraLuminanceCheck": 1.98,
    "CameraLutCheck": 1.11,
    "Check": 0.01,
    "ComplementaryDaylightCheck": 11.23,
    "ComplementaryLightCheck": 15.16,
    "CoolBlueTonalRangeCheck": 4.87,
    "CoolLowKeyCheck": 9.05,
    "CoolSpectralCheck": 5.21,
    "CoolVioletGreenDaylightCheck": 10.43,
    "CyanSkyCityCheck": 4.4,
    "DawnCheck": 0.06,
    "DeferredTableCheck": 3.25,
    "DerivativeTableCheck": 2.23,
    "DiffusedLightCheck": 3.06,
    "DocumentPickerReplyCheck": 0.11,
    "DualNeonCheck": 3.27,
    "EditorPreviewCheck": 0.48,
    "ExperimentalDitherCheck": 1.74,
    "ExtraCheck": 2.23,
    "FinderCheck": 2.21,
    "ForestMistCheck": 7.17,
    "ForestMistHueCheck": 12.29,
    "GeometryCheck": 5.83,
    "HighKeyMixedCheck": 6.54,
    "HybridParallelCheck": 16.06,
    "IdealAmberArchitectureCheck": 7.78,
    "IdealBlueNightLightsCheck": 8.59,
    "IdealCoolKnitCheck": 8.57,
    "IdealCoralPortraitCheck": 6.47,
    "IdealCyanMaterialCheck": 8.02,
    "IdealDaylightGoldCheck": 5.09,
    "IdealDiffuseWarmCheck": 11.26,
    "IdealEmberMaterialCheck": 5.91,
    "IdealFestiveRedGreenCheck": 6.99,
    "IdealGoldenStoneCheck": 5.4,
    "IdealHighKeyVividCheck": 16.28,
    "IdealIvoryCheck": 18.22,
    "IdealLanternGoldCheck": 3.49,
    "IdealLowKeyWarmCheck": 7.33,
    "IdealLuminousGlassCheck": 15.72,
    "IdealMintGrainCheck": 6.36,
    "IdealMixedHighlightCheck": 6.82,
    "IdealNightRadianceCheck": 8.01,
    "IdealNocturneCheck": 3.58,
    "IdealPaleVividCacheCheck": 0.17,
    "IdealPaleVividCheck": 7.45,
    "IdealPrismaticMaterialCheck": 41.76,
    "IdealRainShadowsCheck": 18.5,
    "IdealRoseGoldCheck": 10.54,
    "IdealSoftPortraitCheck": 10.49,
    "IdealSunlitEmberCheck": 15.26,
    "IdealTailoredNeutralCheck": 17.3,
    "IdealTexturedDuskCheck": 11.24,
    "IdealToneCheck": 24.11,
    "IdealTwilightWaterCheck": 12.18,
    "IdealVioletDuskLandscapeCheck": 10.07,
    "IdealVioletPetalsCheck": 8.02,
    "IdealVividLandscapeCheck": 14.09,
    "IdealWarmDuskCheck": 19.54,
    "IdealWatercolorWashCheck": 15.09,
    "IdealYellowFeedbackCheck": 0.37,
    "InfoCheck": 0.22,
    "InitCheck": 0.11,
    "InkCoverageCheck": 6.31,
    "InkThreeCheck": 0.49,
    "InstalledTableCheck": 1.05,
    "JavaBatchIsolationCheck": 0.15,
    "LaunchAnimationGateCheck": 0.14,
    "LocalCheck": 0.8,
    "LowKeyVioletCheck": 7,
    "LuminousGoldCheck": 7.83,
    "MagentaNightCheck": 8.11,
    "MaterialLightCheck": 5.68,
    "MixedWarmCoolShadowCheck": 12.71,
    "MutedDaylightCheck": 3.57,
    "MutedMaterialCheck": 5.26,
    "MutedNeutralCheck": 8.01,
    "MutedWarmBuiltMaterialCheck": 9.4,
    "NeonGamutCheck": 6.51,
    "NeutralShadowCheck": 3.98,
    "NightIlluminationCheck": 28.47,
    "NightLanternCheck": 12.07,
    "OnceCheck": 2.01,
    "OpenCheck": 0.03,
    "OrderedCheck": 2.1,
    "PaleBlueRedMaterialCheck": 11.19,
    "PalePaperWarmInkCheck": 13.39,
    "PanelCheck": 1.39,
    "PastelGamutCheck": 10.25,
    "PastelRoseCheck": 9.98,
    "PastelWarmMaterialCheck": 22.82,
    "PerceptualCheck": 0.04,
    "PerformanceCheck": 11.88,
    "PhotoCheck": 0.61,
    "PixelCheck": 0.93,
    "PortraitPaletteCheck": 13.76,
    "PreviewMemoCheck": 1.72,
    "PreviewSchedulerCheck": 0.12,
    "PrintCheck": 4.22,
    "PrismCheck": 2.16,
    "ProbeCheck": 0.01,
    "ProgressCheck": 0.03,
    "ProjectIndexCheck": 0.66,
    "RegionalCheck": 13.38,
    "RegionalMixtureCheck": 0.77,
    "RegionalRampCheck.shade15435d": 3.82,
    "RegionalRampCheck.shade40186a": 3.83,
    "RegionalRampCheck.shade753045": 4.1,
    "RegionalRampCheck.shade996adc": 3.74,
    "RenderingBench": 2.67,
    "ReplyCheck": 0.01,
    "ReviewShareFileCheck": 0.18,
    "SageSceneCheck.amberCharcoalChecksLarge": 3.05,
    "SageSceneCheck.amberCharcoalChecksSmall": 7.34,
    "SageSceneCheck.firelightFamilyChecksLarge": 3.72,
    "SageSceneCheck.firelightFamilyChecksSmall": 9.77,
    "SageSceneCheck.lavenderFamilyChecksLarge": 2.19,
    "SageSceneCheck.lavenderFamilyChecksSmall": 9.28,
    "SageSceneCheck.oliveCharcoalChecksLarge": 4.59,
    "SageSceneCheck.oliveCharcoalChecksSmall": 11.04,
    "SageSceneCheck.sageFamilyChecks": 3.38,
    "SageSceneCheck.sceneClassificationLarge": 1.35,
    "SageSceneCheck.sceneClassificationSmall": 4.01,
    "SageSceneCheck.sceneRenderChecks": 18.71,
    "SageSceneCheck.starFamilyChecks": 8.1,
    "SageSceneCheck.warmPortraitChecks": 1.69,
    "SaturationCheck": 1.16,
    "SavedPanelPreviewCheck": 0.42,
    "SavedThumbnailQueueCheck": 0.13,
    "SceneFixtureCheck": 0.27,
    "ScreenCheck": 0.95,
    "SerpentineCheck": 9.4,
    "ShadedRoseMaterialCheck": 11.65,
    "SharedPortraitPaletteCheck": 15.39,
    "SkipperAnimeCheck": 3.02,
    "SkipperCheck": 3.99,
    "SkipperHybridCheck": 5.38,
    "SkipperTextureCheck": 8,
    "SmartImageCheck": 2.45,
    "SmoothCheck": 0.78,
    "SpectraCalibrationCheck": 0.81,
    "SpectraLooksCheck.metadataChecks": 1.45,
    "SpectraLooksCheck.render0": 8.95,
    "SpectraLooksCheck.render1": 8.83,
    "SpectraLooksCheck.render2": 9.75,
    "SpectraLooksCheck.render3": 7.72,
    "SpectralGoldCheck": 5.6,
    "SpeedCheck": 0.26,
    "TapCheck": 0.14,
    "UpdatePolicyCheck": 0.05,
    "UploadSessionCheck": 0.06,
    "VioletMaterialCrimsonCheck": 17.7,
    "VisionCheck": 0.01,
    "VividWarmCheck": 4.51,
    "WarmBuiltMaterialCheck": 1.25,
    "WarmGoldCheck": 8.94,
    "WarmGoldEnsembleCheck": 4.06,
    "WarmOliveSkyCheck": 6.98,
    "WireCheck": 0.5
}

# Source bytes at the timing baseline.
SOURCE_SIZES = {
    "IdealWarmArmorProofCheck": 2515,
    "AllTablesCheck": 2487,
    "AnimeRegionalCheck": 1868,
    "AutoArtifactsCheck": 2140,
    "AutoScoreMemoCheck": 4797,
    "AutumnMixedMaterialCheck": 1980,
    "BrightCoastalLightCheck": 2354,
    "BrightCyanMaterialCheck": 1982,
    "CalibrationCheck": 1706,
    "CalibrationV2Check": 4662,
    "CameraLuminanceCheck": 5919,
    "CameraLutCheck": 5154,
    "Check": 772,
    "ComplementaryDaylightCheck": 2078,
    "ComplementaryLightCheck": 2603,
    "CoolBlueTonalRangeCheck": 1951,
    "CoolLowKeyCheck": 1840,
    "CoolSpectralCheck": 1946,
    "CoolVioletGreenDaylightCheck": 2680,
    "CyanSkyCityCheck": 2738,
    "DawnCheck": 1297,
    "DeferredTableCheck": 3538,
    "DerivativeTableCheck": 11576,
    "DiffusedLightCheck": 4146,
    "DocumentPickerReplyCheck": 754,
    "DualNeonCheck": 2895,
    "EditorPreviewCheck": 3206,
    "ExperimentalDitherCheck": 2390,
    "ExtraCheck": 1689,
    "FinderCheck": 5423,
    "ForestMistCheck": 1965,
    "ForestMistHueCheck": 2478,
    "GeometryCheck": 5735,
    "HighKeyMixedCheck": 2323,
    "HybridParallelCheck": 2904,
    "IdealAmberArchitectureCheck": 2304,
    "IdealBlueNightLightsCheck": 2455,
    "IdealCoolKnitCheck": 1666,
    "IdealCoralPortraitCheck": 2366,
    "IdealCyanMaterialCheck": 2254,
    "IdealDaylightGoldCheck": 2236,
    "IdealDiffuseWarmCheck": 2264,
    "IdealEmberMaterialCheck": 2462,
    "IdealFestiveRedGreenCheck": 2428,
    "IdealGoldenStoneCheck": 2206,
    "IdealHighKeyVividCheck": 2015,
    "IdealIvoryCheck": 2549,
    "IdealLanternGoldCheck": 2179,
    "IdealLowKeyWarmCheck": 2747,
    "IdealLuminousGlassCheck": 2682,
    "IdealMintGrainCheck": 2092,
    "IdealMixedHighlightCheck": 2290,
    "IdealNightRadianceCheck": 3341,
    "IdealNocturneCheck": 2212,
    "IdealPaleVividCacheCheck": 2104,
    "IdealPaleVividCheck": 2441,
    "IdealPrismaticMaterialCheck": 10320,
    "IdealRainShadowsCheck": 2589,
    "IdealRoseGoldCheck": 2326,
    "IdealSoftPortraitCheck": 2927,
    "IdealSunlitEmberCheck": 2908,
    "IdealTailoredNeutralCheck": 2927,
    "IdealTexturedDuskCheck": 2541,
    "IdealToneCheck": 141270,
    "IdealTwilightWaterCheck": 2784,
    "IdealVioletDuskLandscapeCheck": 2760,
    "IdealVioletPetalsCheck": 2456,
    "IdealVividLandscapeCheck": 2897,
    "IdealWarmDuskCheck": 2530,
    "IdealWatercolorWashCheck": 3813,
    "IdealYellowFeedbackCheck": 2085,
    "InfoCheck": 1091,
    "InitCheck": 938,
    "InkCoverageCheck": 5142,
    "InkThreeCheck": 2461,
    "InstalledTableCheck": 7607,
    "JavaBatchIsolationCheck": 923,
    "LaunchAnimationGateCheck": 1247,
    "LocalCheck": 1443,
    "LowKeyVioletCheck": 1949,
    "LuminousGoldCheck": 2017,
    "MagentaNightCheck": 1953,
    "MaterialLightCheck": 2988,
    "MixedWarmCoolShadowCheck": 1957,
    "MutedDaylightCheck": 4524,
    "MutedMaterialCheck": 2644,
    "MutedNeutralCheck": 1902,
    "MutedWarmBuiltMaterialCheck": 2048,
    "NeonGamutCheck": 5331,
    "NeutralShadowCheck": 4198,
    "NightIlluminationCheck": 3973,
    "NightLanternCheck": 3663,
    "OnceCheck": 1872,
    "OpenCheck": 1021,
    "OrderedCheck": 2165,
    "PaleBlueRedMaterialCheck": 2028,
    "PalePaperWarmInkCheck": 2061,
    "PanelCheck": 3348,
    "PastelGamutCheck": 3924,
    "PastelRoseCheck": 1951,
    "PastelWarmMaterialCheck": 2745,
    "PerceptualCheck": 534,
    "PerformanceCheck": 7981,
    "PhotoCheck": 1136,
    "PixelCheck": 1672,
    "PortraitPaletteCheck": 4409,
    "PreviewMemoCheck": 5032,
    "PreviewSchedulerCheck": 6006,
    "PrintCheck": 3819,
    "PrismCheck": 4857,
    "ProbeCheck": 646,
    "ProgressCheck": 841,
    "ProjectIndexCheck": 4505,
    "RegionalCheck": 16101,
    "RegionalMixtureCheck": 3439,
    "RegionalRampCheck": 2739,
    "RenderingBench": 2810,
    "ReplyCheck": 781,
    "ReviewShareFileCheck": 1928,
    "SageSceneCheck": 47415,
    "SaturationCheck": 1765,
    "SavedPanelPreviewCheck": 4654,
    "SavedThumbnailQueueCheck": 5003,
    "SceneFixtureCheck": 976,
    "ScreenCheck": 1307,
    "SerpentineCheck": 4232,
    "ShadedRoseMaterialCheck": 2682,
    "SharedPortraitPaletteCheck": 2859,
    "SkipperAnimeCheck": 6167,
    "SkipperCheck": 8798,
    "SkipperHybridCheck": 13636,
    "SkipperTextureCheck": 5758,
    "SmartImageCheck": 9999,
    "SmoothCheck": 2729,
    "SpectraCalibrationCheck": 2929,
    "SpectraLooksCheck": 3391,
    "SpectralGoldCheck": 2032,
    "SpeedCheck": 941,
    "TapCheck": 936,
    "UpdatePolicyCheck": 3286,
    "UploadSessionCheck": 2633,
    "VioletMaterialCrimsonCheck": 2429,
    "VisionCheck": 391,
    "VividWarmCheck": 2500,
    "WarmBuiltMaterialCheck": 2067,
    "WarmGoldCheck": 1851,
    "WarmGoldEnsembleCheck": 1753,
    "WarmOliveSkyCheck": 2038,
    "WireCheck": 2276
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
        return WEIGHTS[name] * max(1, len(source.encode("utf-8")) / SOURCE_SIZES[entry])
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
