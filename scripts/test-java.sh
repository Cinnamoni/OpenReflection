#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
set -eu
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
pkg=org.openreflection.handoff
src=android/app/src/main/java
# Auto-discover new tests/<Name>Check.java entry points. Helpers should
# use another suffix. These files were unregistered on main at 3791157.
# Remove individual names as their legacy assumptions are reviewed.
unregistered=(
  AdvancedCheck
  CartoonCheck
  ChoiceOrderCheck
  DefaultCheck
  EditorTabsCheck
  FullCheck
  GuideCheck
  KuwaharaCheck
  LabCheck
  LookCheck
  NightCheck
  OrchidCheck
  OrchidVioletCheck
  PaperCheck
  PickerCheck
  PreviewCheck
  ProfileCheck
  PureCheck
  QualityCheck
  ReaderCheck
  RecoveryCheck
  RenderCheck
  ResetCheck
  SceneCheck
  SpectraRangeCheck
  StateCheck
  StudioCheck
  StudioNavCheck
  TetrahedralCheck
  TextureCheck
  UltraCheck
  VividCheck
)
files=(tests/RenderingBench.java)
for file in tests/*Check.java; do
  name=${file##*/}
  if [[ " ${unregistered[*]} " == *" ${name%.java} "* ]]; then continue; fi
  files+=("$file")
done
TIMEFORMAT="[java-ci] compile: %3R s"
time java -m jdk.compiler/com.sun.tools.javac.Main -sourcepath "$src" -d "$out" "${files[@]}" tests/LocalEditsReference.java tests/SceneFixture.java
python3 scripts/run_java_tests.py "$out:android/app/src/main/resources" "$pkg" "${files[@]}"
