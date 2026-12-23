#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
set -eu
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
pkg=org.openreflection.handoff
src=android/app/src/main/java
tests=(ReviewShareFileCheck SavedPanelPreviewCheck ProjectIndexCheck LaunchAnimationGateCheck UpdatePolicyCheck SerpentineCheck SmartImageCheck PrismCheck SaturationCheck InstalledTableCheck InkThreeCheck Check UploadSessionCheck TapCheck ReplyCheck InitCheck OpenCheck InfoCheck ProgressCheck SpeedCheck ProbeCheck PhotoCheck WireCheck PanelCheck CalibrationCheck OnceCheck DawnCheck AllTablesCheck SpectraLooksCheck DerivativeTableCheck RegionalCheck RegionalMixtureCheck SkipperAnimeCheck SkipperTextureCheck SkipperHybridCheck NeutralShadowCheck NeonGamutCheck DualNeonCheck MutedDaylightCheck DiffusedLightCheck SageSceneCheck PastelGamutCheck ExperimentalDitherCheck AutoArtifactsCheck AutoScoreMemoCheck RegionalRampCheck OrderedCheck InkCoverageCheck ScreenCheck GeometryCheck PrintCheck ExtraCheck PerceptualCheck SmoothCheck AnimeRegionalCheck VisionCheck LocalCheck FinderCheck CalibrationV2Check CameraLuminanceCheck CameraLutCheck SkipperCheck PerformanceCheck PreviewSchedulerCheck EditorPreviewCheck DeferredTableCheck PreviewMemoCheck RenderingBench)
files=()
tests+=(SavedThumbnailQueueCheck PixelCheck NightLanternCheck PortraitPaletteCheck)
for test in "${tests[@]}"; do files+=("tests/$test.java"); done
files+=(tests/LocalEditsReference.java)
TIMEFORMAT="[java-ci] compile: %3R s"
time java -m jdk.compiler/com.sun.tools.javac.Main -sourcepath "$src" -d "$out" "${files[@]}"
for test in "${tests[@]}"; do
  TIMEFORMAT="[java-ci] $test: %3R s"
  time java -ea -cp "$out:android/app/src/main/resources" "$pkg.$test"
done

