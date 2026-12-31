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
Windows performs its own BLE transfer for remote selections using the same independent Wire and Transfer classes.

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
The Windows radio pipe simulator exercises the shared state machine with independent synthetic fixtures.

The revised transport needs physical testing. On a compatible frame, grant Nearby devices access, tap once and move the phone away. Check that the frame refreshes after disconnect. Repeat with fast transfers disabled. Cancel during a transfer and verify that a new tap starts a separate upload. Check both editors.

## Independent Windows transport

The Windows host keeps the existing pairing store, authenticated phone
selection/copy protocol, and progress strings. It submits the original packed
raster to WindowsRadio, which validates and encodes it using the same Wire
and Transfer classes as Android. The native openreflection_ble.exe is a new
WinRT-only adapter: it discovers the tapped ID in manufacturer data, uses the
actual advertiser address and type, discovers the characteristic uncached,
subscribes, reports the negotiated packet limit and relays opaque writes and
copied notifications. Only the shared open-mode state machine decides acceptance.

Each attempt owns one helper process. The host watchdog bounds discovery and
GATT calls (60 seconds combined) and individual writes and replies (10/30
seconds). Cancellation kills the helper and closes the phone socket.
A lost reply or asynchronous write failure is never retried. After confirmed
commit, the helper releases the connection; a forced-close fallback is
available. Acceptance is distinct from panel refresh and Android save.

Windows defaults to acknowledged writes. The **Fast Bluetooth transfer**
switch in **Settings → Frame & transfer → Transfer** and the send dialog's
**Transfer options** share the same saved preference. It applies to the next
send and survives app restarts. Fast mode is experimental: enable only after
reliable mode has passed on the physical frame.
An adapter without Write Without Response stays in reliable mode; no fallback
is attempted after a WinRT operation fails asynchronously.

The Windows adapter uses Windows 10 version 2004 or newer advertisement APIs.
No new runtime dependencies or vendor SDK are bundled. The superseded
UploadSession has been removed. Rendering utilities and historical wire tests
outside the replacement are retained.

Run bash scripts/test-java.sh for independent Java and Windows pipe tests.
Windows CI builds the helper and runs the existing desktop pairing and
cancellation smoke test. Physical validation remains pending: Windows 10/11,
authorized Skipper, discovery and MTU, six-ink orientation chart, multipart
photo, cancellation during a write, fresh-tap retry, disconnect/refresh and
Android return-copy. Repeat in fast mode only after reliable mode passes.
Rollback by reverting the integration commit; no pairing or project migration.

### Measuring transfer performance

Android uses a serial FrameGatt worker for GATT events. It requests high
priority for either write mode and prefers 2M when the adapter supports it.
The frame and OS choose the actual link. Check the FrameGatt log after a
send for setup, preparation and protocol times, write submissions, negotiated
packet limit and TX/RX PHY (0 unknown, 1 LE 1M, 2 LE 2M, 3 coded). The
priority flag records request submission only. Windows prepares a snapshot
while waiting for the tap. Its final report separates preparation and helper
setup from protocol time. Both rates use encoded bytes through commit.

On each device compare the same saved render in the same write mode at the
same range. Record five runs, median time from tap to acceptance, failures,
and actual refresh after disconnect. Repeat with Fast off/on, a 1M-only
link, cancellation during upload, immediate retry and Android pause/resume.
