#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
set -eu
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
pkg=org.openreflection.handoff
src=android/app/src/main/java
# New tests/<Name>Check.java entry points join the parallel queue automatically.
# Keep helper classes outside that naming convention.
files=(tests/*Check.java tests/RenderingBench.java)
TIMEFORMAT="[java-ci] compile: %3R s"
time java -m jdk.compiler/com.sun.tools.javac.Main -sourcepath "$src" -d "$out" "${files[@]}" tests/LocalEditsReference.java
python3 scripts/run_java_tests.py "$out:android/app/src/main/resources" "$pkg" "${files[@]}"
