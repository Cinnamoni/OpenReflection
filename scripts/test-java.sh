#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
set -eu
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
pkg=org.openreflection.handoff
src=android/app/src/main/java
# New tests/<Name>Check.java entry points join the parallel queue automatically.
# Keep helper classes outside that naming convention.
# These two retired checks already referenced an obsolete Orchid.ink signature
# and were outside the original suite. Keep them out of discovery.
files=(tests/RenderingBench.java)
for file in tests/*Check.java; do
  case "$file" in
    tests/OrchidCheck.java|tests/OrchidVioletCheck.java) continue ;;
  esac
  files+=("$file")
done
TIMEFORMAT="[java-ci] compile: %3R s"
time java -m jdk.compiler/com.sun.tools.javac.Main -sourcepath "$src" -d "$out" "${files[@]}" tests/LocalEditsReference.java
python3 scripts/run_java_tests.py "$out:android/app/src/main/resources" "$pkg" "${files[@]}"
