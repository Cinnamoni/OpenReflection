#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
set -eu
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
pkg=org.openreflection.handoff
src=android/app/src/main/java
tests=(LaunchAnimationGateCheck UpdatePolicyCheck SerpentineCheck SmartImageCheck PrismCheck SaturationCheck InstalledTableCheck InkThreeCheck Check UploadSessionCheck TapCheck ReplyCheck InitCheck OpenCheck InfoCheck ProgressCheck SpeedCheck ProbeCheck PhotoCheck WireCheck PanelCheck CalibrationCheck OnceCheck DawnCheck AllTablesCheck SpectraLooksCheck DerivativeTableCheck RegionalCheck RegionalMixtureCheck SkipperAnimeCheck SkipperTextureCheck SkipperHybridCheck NeutralShadowCheck NeonGamutCheck PastelGamutCheck ExperimentalDitherCheck AutoArtifactsCheck RegionalRampCheck OrderedCheck InkCoverageCheck ScreenCheck GeometryCheck PrintCheck ExtraCheck PerceptualCheck SmoothCheck AnimeRegionalCheck VisionCheck LocalCheck FinderCheck CalibrationV2Check CameraLutCheck SkipperCheck PerformanceCheck PreviewSchedulerCheck EditorPreviewCheck DeferredTableCheck PreviewMemoCheck RenderingBench)
files=()
for test in "${tests[@]}"; do files+=("tests/$test.java"); done
files+=(tests/LocalEditsReference.java)
TIMEFORMAT="[java-ci] compile: %3R s"
time java -m jdk.compiler/com.sun.tools.javac.Main -sourcepath "$src" -d "$out" "${files[@]}"
run_check() {
  local TIMEFORMAT="[java-ci] $1: %3R s"
  time java -ea -cp "$out:android/app/src/main/resources" "$pkg.$1"
}

# Run only these independent rendering fixtures in two lanes.
# Keep benchmarks and the rest of the suite serial.
if [[ ${OR_JAVA_TEST_WORKERS:-1} == 2 ]]; then
  (run_check SpectraLooksCheck && run_check NeonGamutCheck) >"$out/lane-1.log" 2>&1 &
  lane1=$!
  (run_check RegionalCheck && run_check RegionalRampCheck) >"$out/lane-2.log" 2>&1 &
  lane2=$!
  status=0
  wait "$lane1" || status=$?
  wait "$lane2" || status=$?
  cat "$out/lane-1.log" "$out/lane-2.log"
  if (( status != 0 )); then exit "$status"; fi
fi

for test in "${tests[@]}"; do
  if [[ ${OR_JAVA_TEST_WORKERS:-1} == 2 ]]; then
    case "$test" in
      SpectraLooksCheck|NeonGamutCheck|RegionalCheck|RegionalRampCheck) continue ;;
    esac
  fi
  run_check "$test"
done

