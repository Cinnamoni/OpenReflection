# Java regression CI

The required `java-tests` check succeeds only when every Java matrix job
succeeds. Application rendering code and the Android release verification
workflow are unchanged.

## Performance benchmarks

All times measure first Java runner log through the final Java check log.
Hosted runner dispatch, restore time, and CPU contention vary.

| Revision | Complete Java check | Longest test phase | Original coverage |
| --- | ---: | ---: | --- |
| Main run 51426697918 | 64.7s | 48.22s | 94/94 tasks |
| Phase 1 run 51428086663, 4 shards | 47.4s | 32.17s | 94/94 tasks |
| Phase 2 run 51428371477, split suites | 49.5s | 36.00s | 107/107 split tasks |
| Phase 3 run 51429657011, 9 active, warm cache | 49.0s | 16.54s | 108/108 tasks |
| Phase 3 run 51429962291, 6 active, warm cache | 49.2s | 21.50s | 108/108 tasks |
| Phase 3 run 51430346478, six slots, base JVM, cold cache (includes latest main test) | 50.6s | 24.90s | 109/109 tasks |

Phase 2 reduced the largest independent classifier groups but repeated some
JVM/LUT initialisation. Phase 3 combines adaptive scheduling, exact class
caching, and isolated startup sharing. The original eight Sage groups,
the LUT uniqueness assertion across all tables, every original per-mode
comparison, and all four RegionalRamp colour cases remain covered.

## Run locally

- Full Java suite: `bash scripts/test-java.sh`
- Sequential, isolated debugging: `JAVA_TEST_WORKERS=1 JAVA_TEST_BATCH=0 bash scripts/test-java.sh`
- Default classifier JIT profile: `JAVA_TEST_JVM_PROFILE=base bash scripts/test-java.sh`
- Full standard JVM diagnostic: `JAVA_TEST_FAST_CLASSIFY=0 bash scripts/test-java.sh`
- Scheduler and cache tests: `python3 scripts/test_java_ci.py`
- Preview CI plan: `python3 scripts/java_ci.py --plan`

## Future tests

New `tests/*Check.java` files automatically enter the full test inventory,
with existing legacy exclusions explicitly retained. Add independent
groups to the registered group list when a single scenario grows too long.
The original task manifest expands into the split identities and fails
closed if any are missing. Shards recompute the same deterministic task
partition, checking duplicate and missing execution results.

Historical durations are measured with four workers. Source growth
increases the measured weight, and new checks receive a source-based
estimate. Job summaries report measured durations for future refinements.
The scheduler tests exercise 1,000 synthetic tasks, including exact
partition completeness and deterministic balancing. Six slots are
reserved by default, only active slots start Java. To increase capacity,
set Actions variable `JAVA_TEST_SLOTS` to a contiguous JSON array of indices
starting at zero, up to 24 slots. A 30-second check is a performance target,
not a reason to skip cases.

The test-only class cache keys include all Java source files, compiler
driver scripts, the actual JDK launcher, release metadata, and module
image. The cache verifies a complete class-file SHA-256 inventory before
reuse, with fresh compilation on any mismatch. Only one shard uploads it.
No application APK or release artifact is reused by these tests.

Reviewed short checks can share a JVM with isolated class loaders and
assertions enabled. Source changes invalidate batching eligibility until
reviewed; the check still runs in its own JVM. Any missing batch result,
assertion failure, leaked test thread, or unexpected shared JVM state
fails the run. Benchmarks and parallelism checks always have dedicated
processes and ordinary JVM flags.
