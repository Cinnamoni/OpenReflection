# Android CI build performance

The Android build keeps the ARM64 Flutter release command, version checks, the
bundled Skipper LUT comparison, source archive, isolated signing and certificate
verification. It also checks the APK archive and records the Flutter AOT and
asset hashes. Java shards and Flutter tests continue to run on every workflow.

## Cache and build policy

Ordinary main pushes and all pull requests restore Gradle dependencies without
saving large caches. Main refreshes caches when dependency configuration changes
or a comparison is unavailable. Every tenth workflow number on main and manually
dispatched builds can perform cache maintenance. Release dispatches always
compile and verify an APK. The first-party cache action uses an exact key for
Flutter compilation intermediates derived from the resolved packages, Flutter
SDK, release version, Flutter sources, assets and Android/build configuration.
A cache miss simply runs the normal compiler. Manual dispatches do not restore
these intermediates. The generated Pub package timestamp is excluded from the
key, but all dependency data remains included.

The full Flutter SDK cache is shared between the build and Flutter tests.
Pub cache keys incorporate the dependency manifest. Gradle uses a 3 GiB parallel
GC heap and up to four workers in CI. Gradle configuration-cache compatibility
was tested and rejected because the current Flutter/Gradle build could not
serialize its configuration state. Do not enable it in warning mode.

A pull request may reuse an APK only if the current merge commit has the exact
main base as its first parent and every changed path is an allowed documentation
or regression-test path. The candidate comes from a successful main push of
that exact base commit and must pass the package, version and LUT checks.
Missing or incompatible candidates fall back to compilation. A new source ZIP
is always produced from the current commit. Main pushes and manually dispatched
releases always compile. The build job remains a required check.

## Initial benchmark

| Run | Android job elapsed | Notes |
|---|---:|---|
| [Main before](https://github.com/Cinnamoni/OpenReflection/actions/runs/51375272739) | 113.5s | Full build and cache maintenance |
| [First checkout experiment](https://github.com/Cinnamoni/OpenReflection/actions/runs/51375963939) | 73.6s | Rejected: shallow checkout missed tags |
| [Configuration-cache experiment](https://github.com/Cinnamoni/OpenReflection/actions/runs/51376518790) | failed | Build tooling could not serialize configuration |
| [Cold Flutter compilation cache](https://github.com/Cinnamoni/OpenReflection/actions/runs/51377085843) | 66.2s | Correct version, full APK verification |

Version lookup queries remote tag refs directly and preserves the existing
version calculation. Timings vary by runner. Use the workflow step timestamps,
Gradle cache summaries and Android build summary when comparing runs. The
performance notice is informational, and does not weaken build failures.

## Follow-up benchmarks

| Run | Android job elapsed | Notes |
|---|---:|---|
| [Final cold PR build](https://github.com/Cinnamoni/OpenReflection/actions/runs/51377605358/job/158738622050) | 82.1s | Final configuration, cache seed |
| [Final warm PR build](https://github.com/Cinnamoni/OpenReflection/actions/runs/51377605358/job/158739903715) | 52.2s | Exact Flutter cache hit |
| [First main build](https://github.com/Cinnamoni/OpenReflection/actions/runs/51378337618) | 81.3s | Trusted cache seed and dependency refresh |
| [Docs-only PR](https://github.com/Cinnamoni/OpenReflection/actions/runs/51378974517) | 13.7s | Verified exact-base candidate reuse |
| [Next main Java source change](https://github.com/Cinnamoni/OpenReflection/actions/runs/51379283661) | 59.6s | Warm Flutter cache, full Android build and signing |

The two final PR runs used the same release version (2.98, code 298).
The Flutter AOT library and Flutter assets matched SHA-256 exactly; the warm
compile phase fell from 43 to 19 seconds. The first main run also matched
both hashes and passed isolated test signing. Manual publish was not invoked.
The first main push after a build configuration change seeds the shared caches.
Subsequent ordinary main pushes can use those entries read-only.

The docs-only follow-up PR independently verified exact-main-base candidate
reuse in CI. Its Android job revalidated the APK and created a current source
archive in 13.7 seconds. All Java and Flutter tests passed. A subsequent main
Java source change performed a full Android build in 59.6 seconds, restored the
Flutter intermediates, matched the Flutter output hashes, and passed isolated
test signing. No manual publication was invoked.
