# Flutter CI performance

The Android release workflow runs all discovered `test/**/*_test.dart` suites on
an automatically sized matrix of balanced active shards, using four Flutter workers per runner. The stable
`flutter-tests` check is green only when every shard succeeds. Java tests,
APK verification, signing, and publication retain their original dependencies.

## Local reproduction

- Full suite: `flutter pub get && python3 scripts/run_flutter_tests.py`
- Preview the current plan: `python3 scripts/run_flutter_tests.py --plan`
- Reproduce an example nine-way shard: `python3 scripts/run_flutter_tests.py --shards 9 --index 0 --workers 4` (use the count reported by your plan)
- Scheduler/protocol regression tests: `python3 scripts/test_flutter_ci.py`

Every reserved slot independently runs the same planner (`python3 scripts/run_flutter_tests.py --plan`), eliminating the separate planning-job delay. It balances all discovered
files, estimates weight from historical timings and growth in source size, and
estimates new-file costs from test and pump counts. It increases the matrix
as the suite grows. Sixteen slots are reserved by default; only the selected active slots restore the SDK or launch tests. For a larger suite, set repository Actions variable `FLUTTER_TEST_SLOTS` to the contiguous JSON array `[0,1,2,...,23]` (write all integers, without ellipsis) to allow up to 24 active runners. The complete
index range is disjoint and collectively exhaustive. Future files are included
automatically; use measured timings to refine the weights over time. Keep large widget suites in small,
independent files; do not split a single integration test mid-scenario.
Reuse fixture factories and immutable decoded bytes; create new mutable
state, platform mocks and app state per test. Use targeted frame pumping
only for static or known-duration transitions, and keep explicit timing
assertions and full app integration harnesses where they are essential.

The regression manifest records all 293 passing test identities from main
workflow 51395271385. All must still report success; additional tests are
always run. For intentional suite moves or renames update the corresponding
identity after confirming coverage is preserved. The CI runner fails closed
on incomplete reports and missing regressions. Test durations, counts,
cache status and slow suites are written to the Actions job summary.

## Baseline

Main at `0c2a4f845e2dcf67e9e15b276cf4bc57988f2b5b`: Flutter job
83.3 seconds (first to last job-log timestamp), 293 passing tests. The
Flutter test command took approximately 69.0 seconds. Target: 45 seconds
for the complete Flutter check, not only the runner's test command.

The widget test SDK has its own versioned cache, restored from the full pinned
SDK cache on a miss and pruned only after a successful shard. The Android and web artifacts removed from this cache are not used by the native tester. Where possible the exact version-tagged Git checkout is replaced with verified shallow metadata, falling back to the original if version verification fails.
The Android build retains its full SDK cache. Pub packages retain their
existing exact version/lockfile key. Flutter
3.24.5 does not expose a supported persistent widget-test kernel cache
across hosted runners; reuse the pinned SDK/Pub caches and compile fresh in
each shard. Never restore Android AOT intermediates into widget tests, skip
assertions, or share mutable application state across independent tests.

First PR benchmark (run 51400078959, three shards): 293/293 tests passed,
no skips. Test-command times were 34.94, 39.29 and 35.56 seconds; runner
wall times 54.1, 59.4 and 53.4 seconds. Aggregate wall time 65.7 seconds
(earliest shard start to stable required check completion). The subsequent
revision splits the Help and editor stragglers further and uses a scaled
matrix and dedicated widget SDK cache.

Seven-runner adaptive benchmark, PR 160 run 51400895671: all 293 tests
passed on both attempts. Cold (fallback to original SDK): 62.0 seconds
end-to-end; warm dedicated cache: 67.0 seconds including GitHub job dispatch
and one slow cache restore. The native SDK cache was 615 MB vs 786 MB.
Longest test command: 26.34s cold / 22.91s warm. To reduce orchestration
overhead, the next revision plans inside each reserved slot rather than
waiting for a separate GitHub job.

Nine active shards with no serial planning job, run 51401992419: all 293
regressions passed, zero skipped. The first run took 65.4s including
creating and uploading the new SDK cache; individual test commands took
11.37–27.32s. Verified compaction reduced the SDK Git directory from
132 MB to 16 MB while retaining the exact Flutter 3.24.5 framework revision.
Warm-cache run follows this documentation-only revision.

Warm compact SDK run 51402440457: all 293 passed, zero skipped; 52.3s
end-to-end (including final check dispatch), 13.12–26.08s test commands,
505 MB SDK restore. Refreshing scheduling weights from this measured run
and splitting the two remaining 15-second Home suites keeps the longest
single scenario intact while balancing independent cases more evenly.
