# Java regression test performance

Run `bash scripts/test-java.sh` to compile once, automatically discover new
`tests/*Check.java` entry points, and run assertion-enabled JVMs with a bounded
worker pool. The existing legacy exclusions remain explicit. Keep helpers
outside the Check naming convention and include them in the compile step if
needed. The Sage scene groups are independently queued.

## Reproduce timings

Use the same checkout, JDK and machine for comparisons:

```sh
bash scripts/test-java.sh
JAVA_TEST_FAST_CLASSIFY=0 bash scripts/test-java.sh
JAVA_TEST_WORKERS=1 bash scripts/test-java.sh
```

The CI Temurin 17 runner uses up to four workers. The classifier correctness
checks use HotSpot C1 and allow large-method compilation, avoiding interpreter
time for the large SageScene classifier. Other checks, including performance
and rendering benchmarks, keep default compilation settings. Unsupported JVMs
fall back to defaults with a log message. Add future pure classifier checks to
the explicit fast-check set after verifying that they do not assert runtime
performance. All checks retain assertions and failures still fail the job.

The scene fixtures construct the original band and phase colours once and copy
repeated rows. A direct-formula regression test guards the row copies.
All 6,655 original fixture arrays compared equal in a separate local harness.

## Benchmark

Single complete java-tests job per revision, same CI workflow and worker cap:

| Run | Entry points | Tasks | Test phase | Job elapsed |
|---|---:|---:|---:|---:|
| [Main before](https://github.com/Cinnamoni/OpenReflection/actions/runs/51369834153/job/158711517081) | 72 | 79 | 321.9s | 332.9s |
| [Classifier JVM flags](https://github.com/Cinnamoni/OpenReflection/actions/runs/51371204993) | 72 | 79 | 145.1s | 154.0s |
| [Flags and fixture generation](https://github.com/Cinnamoni/OpenReflection/actions/runs/51372209510) | 73 | 80 | 72.9s | 79.7s |

Runner variability affects these measurements. The goal is the entire Java job
below two minutes. CI prints elapsed test time and slowest tasks in the job
summary, and reports whether the 110-second test-phase target was met, allowing
time for checkout and compilation. The target is informational to avoid
misclassifying a slow runner as a functional regression. Keep regular
measurements and adjust scheduling weights when the suite grows.
