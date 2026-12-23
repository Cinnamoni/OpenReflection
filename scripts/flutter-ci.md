# Flutter CI performance

The Android release workflow runs all discovered `test/**/*_test.dart` suites on
three balanced shards, using four Flutter workers per runner. The stable
`flutter-tests` check is green only when every shard succeeds. Java tests,
APK verification, signing, and publication retain their original dependencies.

## Local reproduction

- Full suite: `flutter pub get && python3 scripts/run_flutter_tests.py`
- Single CI shard: `python3 scripts/run_flutter_tests.py --shards 3 --index 0 --workers 4`
- Scheduler/protocol regression tests: `python3 scripts/test_flutter_ci.py`

The three indices 0, 1, 2 are disjoint and collectively exhaustive. Future
test files are included automatically, with default weights until timing
data justify a more accurate weight. Keep large widget suites in small,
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

The Flutter SDK and Pub packages are already keyed and cached. Flutter
3.24.5 does not expose a supported persistent widget-test kernel cache
across hosted runners; reuse the pinned SDK/Pub caches and compile fresh in
each shard. Never restore Android AOT intermediates into widget tests, skip
assertions, or share mutable application state across independent tests.
