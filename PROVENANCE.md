# Provenance and limits of the review

The public repository began with Alpha 15. Its original implementation remains in Git history. The project changed its licence to GPL-3.0-only after the Alpha 15 release. The 1.00 changes are based on that public code and the project's test fixtures.

| Area | Origin and verification |
| --- | --- |
| Frame access | Earlier work included inspection of the decompiled official Android application and experiments with a user-owned 13.3-inch frame. The team had access to the old code. This is not a clean-room implementation. |
| Wire helpers | Identity, Init, Info, Reply and Photo were revised for 1.00 using the project's compatibility requirements. The Android transport, session controller, raster conversion and synthetic tests build on earlier OpenReflection work. |
| Image compression | A Java sliding-window encoder uses a hash of three input bytes and a ring of candidate positions. WireCheck independently decodes synthetic images and verifies checksums. No external compression library is bundled. |
| Colour | Older private experiments could read profiles from the installed official app. Alpha 10 introduced local generation. OpenInk 2 uses six synthetic RGB anchors and optional user camera samples. The 18-byte palette and generated colour grid use internal palette order. OpenInk 3 adds an OKLab correction field fitted to local camera samples. Reference values are estimates. |
| Editor and icon | Project Flutter and Android sources and vector artwork. Version 1.00 replaces the earlier icon with a lilac mountain and reflection drawn from geometric shapes. |
| Build tools | Gradle 8.7 wrapper JAR from gradle/gradle v8.7.0. The wrapper and distribution are checked against Gradle's [published hashes](https://gradle.org/release-checksums/). |

The official APK was unavailable for a side-by-side audit. A code rewrite cannot establish the legal basis of historical decompilation or certify every contribution. Maintain a record of independently obtained measurements, test conditions and permissions. Revisit any disputed material before redistributing it.

## Optional installed-app calibration

The earlier OpenReflection compatibility record for Reflection Frame 1.5.5 identifies the six-colour Default v2 asset and its SHA-256 fingerprint. InstalledFrame uses Android package visibility and PackageManager resources to read that single data file locally. The repository contains a format adapter, fingerprint and synthetic tests. It contains no vendor table or executable code from that package. The dependency audit pins the adapter and manifest. Presets store an index only. No claim of official affiliation or exact renderer parity is made.
