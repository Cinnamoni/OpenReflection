#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
set -eu
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
pkg=org.openreflection.handoff
src=android/app/src/main/java
tests=(UpdatePolicyCheck SerpentineCheck SmartImageCheck PrismCheck SaturationCheck InstalledTableCheck InkThreeCheck Check UploadSessionCheck TapCheck ReplyCheck InitCheck OpenCheck InfoCheck ProgressCheck SpeedCheck ProbeCheck PhotoCheck WireCheck PanelCheck CalibrationCheck OnceCheck DawnCheck AllTablesCheck SpectraLooksCheck DerivativeTableCheck RegionalCheck RegionalRampCheck OrderedCheck InkCoverageCheck ScreenCheck GeometryCheck PrintCheck ExtraCheck PerceptualCheck SmoothCheck AnimeRegionalCheck VisionCheck LocalCheck FinderCheck CalibrationV2Check CameraLutCheck MeasuredEngineCheck PerformanceCheck PreviewSchedulerCheck RenderingBench)
files=()
for test in "${tests[@]}"; do files+=("tests/$test.java"); done
files+=(tests/PreviewReference.java tests/LocalEditsReference.java)
java -m jdk.compiler/com.sun.tools.javac.Main -sourcepath "$src" -d "$out" "${files[@]}"
for test in "${tests[@]}"; do java -ea -cp "$out" "$pkg.$test"; done
