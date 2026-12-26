# SPDX-License-Identifier: GPL-3.0-only
import csv
import statistics
import sys

with open(sys.argv[1], newline='') as f:
    rows = list(csv.DictReader(f))
for case in dict.fromkeys(r['case'] for r in rows):
    data = [r for r in rows if r['case'] == case]
    java, native = (statistics.median(int(r[key]) for r in data) / 1e6
                    for key in ('java_ns', 'native_ns'))
    print(f'{case}: {java:.2f} ms Java, {native:.2f} ms JNI, '
          f'{(native/java-1)*100:+.1f}% elapsed time, n={len(data)}')
