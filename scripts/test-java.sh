#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
set -euo pipefail
pkg=org.openreflection.handoff
src=android/app/src/main/java
# The planner and compiler use the same inventory.
file_list=$(python3 scripts/java_ci.py --files)
mapfile -t files <<< "$file_list"
cache=${JAVA_TEST_CLASS_DIR:-}
compile() {
  local destination=$1
  TIMEFORMAT="[java-ci] compile: %3R s"
  time java -m jdk.compiler/com.sun.tools.javac.Main -sourcepath "$src" -d "$destination" "${files[@]}" tests/LocalEditsReference.java tests/SceneFixture.java tests/JavaCheckBatch.java
}
if [[ -n "$cache" ]]; then
  key=${JAVA_TEST_FINGERPRINT:-$(python3 scripts/java_ci.py --fingerprint)}
  if python3 scripts/java_ci.py --check-cache "$cache" --key "$key"; then
    echo "[java-ci] exact class cache hit"
  else
    # Only replace the compiled output subdirectory in the designated cache.
    mkdir -p "$cache"
    rm -rf -- "$cache/classes"
    mkdir -p "$cache/classes"
    compile "$cache/classes"
    python3 scripts/java_ci.py --write-cache "$cache" --key "$key"
  fi
  out="$cache/classes"
else
  out=$(mktemp -d)
  trap 'rm -rf "$out"' EXIT
  compile "$out"
fi
python3 scripts/run_java_tests.py "$out:android/app/src/main/resources" "$pkg" "${files[@]}"

# Independent Android transfer protocol tests run outside the legacy test package.
frame_out=$(mktemp -d)
java -m jdk.compiler/com.sun.tools.javac.Main -d "$frame_out" \
  "$src"/org/openreflection/{Wire,Transfer,Remote}.java tests/frame/Checks.java \
  desktop/java/org/openreflection/WindowsRadio.java tests/frame/WindowsRadioChecks.java \
  "$src"/org/openreflection/handoff/TapLink.java desktop/java/org/openreflection/handoff/WindowsTap.java \
  tests/frame/RelayChecks.java
java -cp "$frame_out" org.openreflection.Checks
java -cp "$frame_out" org.openreflection.WindowsRadioChecks
java -cp "$frame_out" org.openreflection.handoff.RelayChecks
rm -rf -- "$frame_out"

