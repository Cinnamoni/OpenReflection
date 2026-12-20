# Paperlesspaper V3 experimental integration

Select Paperlesspaper V3 in the profile picker. It uses its own calibration and Adaptive Regional 6D together; independent colour and dither controls are not supported for this profile. Existing profile IDs are unchanged. The renderer accepts explicit dimensions and uses the existing cancellation checkpoint. The application still uses its existing portrait canvas sizes; this change does not add support for new hardware resolutions.

Calibration source: Paperlesspaper DKE 13.3-inch measurements, https://docs.paperlesspaper.de/panels/dke-13-3-inch. Apache-2.0 redistribution licence confirmed by project owner, not independently verified. See NOTICE.md. The bundled binary is hash-pinned in scripts/reviewed.sha256. No manufacturer LUT is bundled.

Run `bash scripts/test-java.sh`, `flutter test`, `flutter build apk --debug` on a machine with Flutter and Android SDK 34. Physical panel validation remains necessary. The integration was tested with desktop Java; Flutter and Android SDK were unavailable in the editing environment.
