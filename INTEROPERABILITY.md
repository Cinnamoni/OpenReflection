# Frame interoperability

OpenReflection prepares an image locally for a 13.3-inch frame. A tap selects the nearby device. The application uses Android NFC and Bluetooth Low Energy and checks the frame's own response before sending a single picture. It supports the tested open mode only. A locked, personalised or incompatible response ends the attempt.

## Evidence and scope

Earlier tests on firmware 0.1.22 established that a fresh tap and an accepted upload followed by disconnection can refresh the frame. Those observations predate the 1.00 rewrite. The current implementation uses known message fields and synthetic examples from earlier project work. See [provenance](PROVENANCE.md) and the [test checklist](docs/transfer.md).

Use the public platform APIs, independently documented behaviour and synthetic examples for new work. Do not include decompiled listings, private identifiers, vendor data tables, firmware images, protected credentials or unrelated implementation details. Do not bypass frame access controls.

## Reproduce the checks

Run `bash scripts/test-java.sh` with JDK 17 or later and `flutter test` with the SDK specified in the README. On hardware, start with a replaceable picture. Test cancellation, a second tap, fast and normal transfers and the final display after disconnect. For colour verification, record lighting, firmware and camera conditions. Keep raw photographs private.
