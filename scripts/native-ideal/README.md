# Skipper Ideal native experiment

This Linux benchmark tests two JNI replacements against the Java renderer at `1ad1fbc` (PR #295). It builds temporary copies of three classes. It leaves the Android build and app sources untouched.

Run `bash scripts/native-ideal/run.sh` with a Linux JDK 21, GCC 14 and Python 3. Run on the target CPU because the compiler uses `-march=native`. The host build does not produce an APK. The experimental diffusion loop has no preview cancellation checkpoints and only handles the unmodified Ideal base table at 100% strength without edge damping.

## Method

The runner compares the 37-render parity streams with both implementations, including proof scores and 55 gate masks. It then alternates Java-first and native-first in a single JVM. Each timed pair starts with independent copies of identical pixels. The runner checks packed output and mutated preview arrays after each pair. The native timings include JNI calls, array transfers and temporary allocations. The artifact and warm-pixel counters use the existing Java worker pool. Diffusion is serial with 128-bit channel vectors and floating-point contraction disabled.

Each kernel has three warm-up pairs and ten measured pairs at full resolution. Each 1200 × 1600 scene has two warm-up pairs and six measured pairs. A single sampled blue bit changes between pairs to prevent an identical sample cache hit. Scene times cover scene configuration and rendering of prepared pixels. They exclude file decoding, UI, transfer and source image preparation.

The final two CSV columns report native calls. The twilight fixture uses native counters only. Random colour and textured dusk use native base diffusion plus counters. Specialist diffusion and proof scoring remain in Java. These synthetic scenes are not representative of all photographs or Android hardware.

## Results on AMD EPYC 9V74, OpenJDK 21, GCC 14.2

Median elapsed times in milliseconds. Positive changes mean more time.

| Workload | Java | JNI | Change |
|---|---:|---:|---:|
| Base diffusion | 146.81 | 275.98 | +88.0% |
| Both counter passes | 24.58 | 17.24 | −29.8% |
| Twilight (scene 3) | 1069.43 | 1013.58 | −5.2% |
| Random colour (scene 10) | 2020.20 | 2183.17 | +8.1% |
| Textured dusk (scene 4) | 618.14 | 710.73 | +15.0% |

Keep Java diffusion. The modest twilight difference is within run-to-run variation. Benchmark counters alone on an ARM phone before considering integration. The desktop results do not establish an Android speedup.

### Raw measurements

```csv
case,round,java_ns,native_ns,diffusion_calls,count_calls
diffusion,0,137110575,253153237,1,0
diffusion,1,141554306,248610543,1,0
diffusion,2,156858504,280954272,1,0
diffusion,3,146578454,231644458,1,0
diffusion,4,130953101,274192047,1,0
diffusion,5,144894091,235931216,1,0
diffusion,6,147031737,279277260,1,0
diffusion,7,187823940,344994585,1,0
diffusion,8,180674475,302030060,1,0
diffusion,9,190908926,277762623,1,0
counts,0,22525441,24124904,0,2
counts,1,25501562,17086925,0,2
counts,2,23656681,12370732,0,2
counts,3,21604378,11552507,0,2
counts,4,19017114,14752729,0,2
counts,5,33375702,21388866,0,2
counts,6,18800245,17398316,0,2
counts,7,43007259,16410821,0,2
counts,8,38705793,25955178,0,2
counts,9,32797758,27231729,0,2
scene3,0,1044416716,1139281164,0,5
scene3,1,1110667229,1008182740,0,5
scene3,2,1014704320,990346891,0,5
scene3,3,1145935915,1051253832,0,5
scene3,4,1094448083,993403509,0,5
scene3,5,947466243,1018974698,0,5
scene10,0,1856143507,2164874694,1,4
scene10,1,2142717491,2324347368,1,4
scene10,2,2249247431,2191982094,1,4
scene10,3,1983035111,2174354476,1,4
scene10,4,2057360979,2433320381,1,4
scene10,5,1625387853,2132182714,1,4
scene4,0,612892020,797092350,1,4
scene4,1,535865725,690350445,1,4
scene4,2,644483825,723544831,1,4
scene4,3,649535161,748174271,1,4
scene4,4,623378865,664514090,1,4
scene4,5,537575963,697923453,1,4
```
