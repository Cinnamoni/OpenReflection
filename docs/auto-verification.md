# Auto verification and validation

Auto retains the current edit as candidate zero and compares each finalist against the same visible crop. The crop follows the candidate when framing is unlocked. The screening stages run at widths of 150, 300 and 600 pixels. Strong, stable leaders on straightforward scenes reduce the search budget. Difficult scenes keep a wider shortlist. Fast and power-constrained Balanced check up to three native candidates. Balanced normally checks up to six and Thorough up to eight.

## How to read the estimate

The existing 600 px simulation supplies 75% of the pre-penalty score. The remaining 25% comes from mixed pigment fidelity on the 1200 px raster using the active paper palette. The native scan integrates signed luminance and two chroma residuals across 4, 8 and 16 pixel cells with weights of 20%, 55% and 25%. These are spatial proxies for viewing distance. They have no validated mapping to a particular number of centimetres. Full 48 pixel tiles inside the crop contribute. The scan emphasizes dark and smooth regions and gives the three worst supported tiles a combined 10% share. The four existing native artifact penalties still apply. Missing or incompatible native replies fall back to the complete 600 px ranking. A crop too small for any tile uses the existing four-risk response.

When a verified winner beats the current edit by at most half a point, Auto keeps the current edit and displays the original scores. A clear lead requires stability across resolutions. Labels are heuristics. No confidence percentages have been calibrated.

Enable preference learning and open Library → Sent → a direct delivery → Rate frame result after seeing the refreshed frame. Votes are local, scoped to frame model and replaceable per record. A maximum of 24 votes per model influences brightness, saturation and texture preferences. The correction is capped at three points before native verification. Reset learned preferences clears both frame votes and comparison learning. Removing a delivery does not erase its prior vote. There is no network dependency.

## Reproduce the JVM measurements

From the repository root with JDK 21, use a fresh directory for compiled classes.

```sh
out=$(mktemp -d)
java -m jdk.compiler/com.sun.tools.javac.Main -sourcepath android/app/src/main/java -d "$out" \
  tests/RenderingBench.java tests/AutoScoreMemoCheck.java tests/AutoArtifactsCheck.java \
  tests/AutoVerificationCheck.java tests/AutoPerformanceBench.java tests/AutoSceneBench.java
for name in AutoArtifactsCheck AutoScoreMemoCheck AutoVerificationCheck AutoPerformanceBench AutoSceneBench
do
  java -ea -Xmx768m -cp "$out:android/app/src/main/resources" "org.openreflection.handoff.$name"
done
```

The benchmark measures prepared native scoring on eight seeded packed rasters, with 12 warm-ups and 31 timed iterations per mode. A local Linux OpenJDK 21 run with nine reported processors gave these results.

| Native verification path | Median ms | p95 ms |
| --- | ---: | ---: |
| Original four-risk scorer at 6cbc491 | 21.79 | 24.09 |
| Refactored four-risk scorer, mode 0 | 23.23 | 36.58 |
| Multiscale serial, mode 1 | 24.95 | 28.28 |
| Multiscale parallel, mode 2 | 7.97 | 9.90 |

The original measurement used the same warm-up and timing loop calling AutoArtifacts.measure on the original revision. The prepared native cache adds one short per 4 × 4 cell, about 232 KiB for a full panel. Under memory pressure the scorer uses the serial path without the prepared cache. Rendering remains serialized across candidates. Verification divides independent tile rows across the existing bounded render pool and reduces results in fixed row order.

AutoSceneBench uses seven procedural patterns at varying intensities with three actual Regional dithering settings per scene. In 100 comparisons, 18 winners changed. The first variant won 10 times with the previous score and 11 times with the new score. It was retained 19 times with near-tie protection. This measures sensitivity to scoring changes. It cannot measure user preference.

## Device validation still required

Compare the same input set on baseline and candidate builds with identical calibration, locks, render budget and learned settings. Alternate build order, record cold and warm elapsed time to the applied result, peak process memory, thermal state and the selected recipes. Include simple images and difficult shadows, skin, gradients, illustrations and text. Compare physical outputs in randomized order under consistent illumination. Keep a held-out set for threshold validation. Report top-one and top-three agreement separately from the synthetic checks. No end-to-end speed, peak RAM or physical preference target has been established by these JVM timings.
