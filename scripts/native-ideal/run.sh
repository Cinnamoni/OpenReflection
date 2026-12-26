#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Linux host, JDK 21, GCC 14, Python 3. No Android source or binary changes.
set -euo pipefail
cd "$(dirname "$0")"
src=../../android/app/src/main
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
jdk=${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")}
g++ -std=c++17 -O3 -ffp-contract=off -march=native -fopenmp-simd -Wall -Wextra \
    -I"$jdk/include" -I"$jdk/include/linux" -shared -fPIC ideal.cpp -o "$work/libideal.so"
python3 instrument.py "$src/java" "$work"
"$jdk/bin/javac" -encoding UTF-8 -sourcepath "$src/java" -d "$work" "$work"/*.java \
    ../ideal-parity/IdealParity.java NativeIdeal.java
run() {
    "$jdk/bin/java" -XX:-UsePerfData -Xmx768m -Djava.library.path="$work" -cp "$work:$src/resources" \
        org.openreflection.handoff.NativeIdeal "$@"
}
run false > "$work/java.dat"
run true > "$work/native.dat"
cmp "$work/java.dat" "$work/native.dat"
run | tee "$work/results.csv"
python3 summary.py "$work/results.csv"
