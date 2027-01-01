# Performance checks

Pull requests run two synthetic workloads. No frame, personal workspace, paired device or downloaded artwork is needed. Read the job summaries for values, relative changes and warnings. The raw sample summaries are also logged under `OR_METRICS`.

## Reproduce

- Run `flutter pub get` and `python3 scripts/performance_audit.py --ui` on Linux with the repository Flutter version. This selects the Windows layout in a Flutter widget test, with platform calls mocked. Home time covers app launch through settled frames with language assets already loaded. Library time starts at the command palette selection. Scrolling measures CPU wall time to jump and pump one frame at twenty offsets. These are headless timings, excluding native window creation, filesystem thumbnails, physical input and GPU presentation.
- Build the desktop backend as in the Windows job. Run `python scripts/performance_audit.py` with Java 17 on PATH. Temporary directories hold the generated gradient, projects and exported images. The script measures worker startup to catalogue and settings, full panel render requests using Skipper Balanced and Skipper Quality (internal name Skipper Ideal), and live preview. The first render per profile and first preview are warmups. Each render changes brightness. Report the median of three full requests and the median and nearest-rank p95 of twenty drafts.
- The desktop run also compares snapshot bytes through JSON and binary replies, measures a single-project backup, starts a fresh worker and reopens the project through the first recovered proof, and exports four images with queue checkpoints. Queue writes count acknowledged save requests rather than filesystem operations. A separate JVM imports twelve copies of the synthetic image and requests scaled crops. Peak working set includes that JVM and excludes Flutter composition.

## Interpret

These checks measure workloads, not end-user speed guarantees. Startup, Library opening, recovery, archive, batch, transport and collage measurements are single trials per job. Compare several runs on the same runner image before attributing changes to a commit. Keep the reference values in `scripts/performance_audit.py` under review. Change them only after reviewing the corresponding job logs and retaining the original fixture or documenting a new one.

A duration, byte count, request count or memory increase over 25% produces a warning. Throughput falling more than 20% also warns. Timing differences never fail a check. A failed operation, missing fixture, invalid result or incompatible response does fail the check. Use the existing transport benchmark for repeated encoding and allocation samples. Measure physical Android and Windows launch, frame pacing and device transfers separately.

## Android release device checks

The Android device workflow compares ordinary and experimental R8 release APKs
on a fresh API 34 x86-64 emulator. It uses the repository's synthetic lake
fixture, verifies packaged pigment resources byte-for-byte and installs the
experimental APK over the ordinary APK. The device must still offer the saved
project after the upgrade. CI checks editor mode changes, Auto, comparison,
Apply, Library, backgrounding and 200% text. Java protocol fixtures exercise
simulated radio failures separately.

The job summary reports APK bytes and median cold Activity start for three
force-stopped launches per build. It also waits for an accessible Home action
on every start. Timing is diagnostic because shared runner loads vary.
The experiment uses an explicit Gradle init script without adding dependencies.
It cannot sign or publish the distribution APK. Before enabling shrinking in
the normal build, compare ARM64 size, cold startup and frame timing on a phone,
exercise real Bluetooth and NFC, and confirm hardware calibration, imported
tables, backup restoration and large Library browsing. Baseline profile
generation needs representative device traces before inclusion.
