#!/usr/bin/env bash
# Run from a checkout with Java 17+ and the comparison revision available.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
base=${1:-c4e7fc83a1b8d3e1a635faa6ddd8a6a9a45b3cfa}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
src=android/app/src/main
resources=resources/org/openreflection/handoff
git archive "$base" "$src/java" "$src/$resources/ideal.bin" "$src/$resources/ideal-yellow-grid.bin.gz" | tar -x -C "$work"
compare_revision() {
    local root=$1 label=$2
    javac -encoding UTF-8 -sourcepath "$root/java" -d "$work/$label" scripts/ideal-parity/IdealParity.java
    java -Xmx768m -cp "$work/$label:$root/resources" org.openreflection.handoff.IdealParity > "$work/$label.dat"
}
compare_revision "$work/$src" original
compare_revision "$src" candidate
cmp "$work/original.dat" "$work/candidate.dat"
echo 'Ideal gates, packed ink, preview pixels, artifact counts and scores match.'
