# Sending one image to a Reflection Frame

OpenReflection uses Android's NFC reader and Bluetooth Low Energy APIs. The new transport is licensed under [GPL-3.0-only](../LICENSE). It has no vendor SDK dependency. The project learned protocol details through earlier interoperability work involving the official application and experiments with a 13.3-inch frame. Version 1.00 rewrites the protocol helpers using the project’s existing tests and known behaviour. See [interoperability](../INTEROPERABILITY.md) for the limits of this work.

## Android sender

The Android transport and its simulator were supplied as Java source in
OpenReflection-Android.zip. The author describes an independent implementation
from a behavioral brief derived from the previous project. Integration code
was developed with access to the project. No prebuilt AAR is bundled.

Both Flutter and Classic Studio submit the original packed raster to
[FrameSender](../android/app/src/main/java/org/openreflection/FrameSender.java)
through the activity adapter. The sender validates and compresses a snapshot
on a worker. Flutter arms NFC after displaying the tap prompt. Classic arms
when its prompt is published. The first valid NDEF selection ends tag reading.
Only a matching BLE advertisement can start a direct upload. The phone remote
uses the same NFC owner and the existing pairing shared with Library sync.
Windows still performs its own BLE transfer for remote selections.

[Wire](../android/app/src/main/java/org/openreflection/Wire.java) checks frame
eligibility. [Transfer](../android/app/src/main/java/org/openreflection/Transfer.java)
requires both the last write completion and a successful frame reply per
command. Only confirmed commit reaches 100% and permits local sent history.
Disconnect permits refresh. Physical display success requires observation.

Reliable writes are the default for unset preferences. Existing explicit
fast-mode choices are retained. A failed transfer after fast writes disables
them for the next attempt. Never run two engines against the same tap.
Roll back by reverting the integration commit and rebuilding the Android app.
There is no data migration.

## Verification

Run `bash scripts/test-java.sh` with JDK 17 or newer. The Android simulator
in [Checks](../tests/frame/Checks.java) exercises the codec, fragmented BLE
responses, write ordering, cancellation and encrypted phone handoff.
The original session tests still cover the Windows implementation.

The revised transport needs physical testing. On a compatible frame, grant Nearby devices access, tap once and move the phone away. Check that the frame refreshes after disconnect. Repeat with fast transfers disabled. Cancel during a transfer and verify that a new tap starts a separate upload. Check both editors.
