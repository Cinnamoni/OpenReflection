#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Compare the Android roadmap baseline with the working tree using the same JDK.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
base=$(git rev-parse --verify "${1:-be76ce4bf2617fa4ef2eaa80f8cf867d1b451ade}^{commit}")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
src=android/app/src/main
git archive "$base" "$src/java" "$src/resources" | tar -x -C "$work"
render_fixture() {
    local root=$1 label=$2
    mkdir -p "$work/$label/out"
    java -m jdk.compiler/com.sun.tools.javac.Main -encoding UTF-8 -sourcepath "$root/java" \
        -d "$work/$label" scripts/ideal-parity/UiParity.java
    java -Djava.awt.headless=true -cp "$work/$label:$root/resources" \
        org.openreflection.handoff.UiParity "$work/$label/out"
}
render_fixture "$work/$src" baseline
render_fixture "$src" candidate
diff -rq "$work/baseline/out" "$work/candidate/out"
echo "Packed ink, image messages and JDK PNGs match $base on all three Skipper tables."
