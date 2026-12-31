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
NFC selection protocol, and progress strings. It submits the original packed
raster to WindowsRadio, which validates and encodes it using the same Wire
and Transfer classes as Android. The native openreflection_ble.exe is a new
WinRT-only adapter: it discovers the tapped ID in manufacturer data, uses the
actual advertiser address and type, discovers the characteristic uncached,
subscribes, reports the negotiated packet limit and relays opaque writes and
copied notifications. Only the shared open-mode state machine decides acceptance.

Each attempt owns one helper process. The host watchdog bounds discovery and
GATT calls (60 seconds combined) and individual writes and replies (10/30
seconds). Cancellation kills the helper and closes the phone socket. Once the
phone's authenticated NFC selection is accepted, the phone socket closes;
the PC completes the upload itself.
A lost reply or asynchronous write failure is never retried. After confirmed
commit, the helper releases the connection; a forced-close fallback is
available. A successful NFC tap only identifies the frame. Windows reports
acceptance after the frame confirms commit. Check the visible panel refresh separately.
If **Keep sent photos** is enabled, Windows can record the accepted photo in
its own Sent history. Copying between devices is a separate Library Sync
operation; sending from Windows does not return a copy to Android.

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
photo, cancellation during a write, fresh-tap retry, authenticated NFC
selection and phone disconnection, Windows frame acceptance, physical panel
refresh, optional Windows Sent history and separate Library Sync. Repeat in
fast mode only after reliable mode passes.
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

### Lossless transfer compression

The Android and Windows senders compare three parses of the same packed
raster. The original one-candidate search wins ties. The other two search up
to eight recent positions and the last also looks ahead one byte. All use
the existing 2048-byte window, 3–16 byte matches and original raster CRC.
The decoder fixtures check exact pixels, padding, CRC and selection of each
strategy. The frame still receives one encoded stream.

Local OpenJDK 21 benchmark against 56b1a4a, 960,000 raw bytes per case.
Counts exclude control commands and include block headers at a 509-byte
characteristic limit. Timings are median CPU-side wall time for encoding
over seven runs after three warmups. These are not radio measurements.

| Input | Bytes before → after | Writes before → after | Encode ms before → after |
| --- | ---: | ---: | ---: |
| Six-ink photo, china.jpg | 670162 → 615865 | 1330 → 1222 | 21 → 57 |
| Six-ink photo, flower.jpg | 668622 → 618872 | 1326 → 1228 | 20 → 60 |
| Six-ink photo, grace_hopper.jpg | 667807 → 613695 | 1325 → 1217 | 22 → 62 |
| Synthetic cel shading | 315352 → 226355 | 626 → 449 | 12 → 53 |
| Binary gradient | 494318 → 369419 | 981 → 733 | 12 → 76 |
| Flat bands | 120009 → 120009 | 239 → 239 | 10 → 14 |
| Six-ink random noise | 1032031 → 1031016 | 2047 → 2045 | 27 → 50 |

Photo inputs used local scikit-learn and Matplotlib samples resized by
nearest neighbour to 1200 × 1600 and dithered with left-to-right Floyd–
Steinberg to nearest RGB black, white, yellow, red, blue or green. They
exercise the codec independently of the app renderer and its colour tables.
The seeded gradient fixture in tests/frame/Checks.java runs in Java CI.

### Adaptive pacing (experimental)

On Android or Windows, open Settings → Frame & transfer → Transfer. Enable
Fast Bluetooth transfer, then Adaptive pacing. The second switch is off by
default, is saved locally and only takes effect with Fast enabled. Use the
setting on the sending device. For a PC send the phone handles NFC only.

The sender needs write-without-response support and a characteristic limit
of at least 244 bytes. Windows also requires a helper that advertises the
group extension. Otherwise existing Fast or reliable pacing applies. Each
attempt starts fresh. The first and last fragments, commands and block
replies remain reliable. Only after a confirmed block of at least 32
fragments may the periodic acknowledgement interval grow from 8 to 16 and
then 32. Sequence numbers still wrap every eight fragments. A completion
taking at least 250 ms or a block average rising by more than 50% resets
the interval to eight with a two-confirmation cooldown. Timing thresholds
are initial heuristics. No write with uncertain delivery is retried.

Windows can group two to four adjacent interior writes into one pipe
request. With --adaptive the helper advertises bit 14 alongside bit 15
(write without response). Group requests set both bits and carry the
count, then length-prefixed packets. The helper waits for each WinRT
operation in order, returning one completion only after all succeed.
There is no change to the BLE frame format or number of BLE writes.

The Java timed fixture sends 600,000 encoded bytes at a 509-byte limit.
With a stable simulated link, 1,193 writes include 163 acknowledged in
fixed Fast mode vs 68 adaptive, including three control writes. Windows
needs 368 pipe requests vs 1,193. This measures operation counts only.

For hardware validation, run five alternating fixed and adaptive Fast
sends per host using the same photo, range and adapter. Record packet
limit, peak interval, backoffs, elapsed time, acceptance and physical
refresh. Compare a six-ink orientation chart and a busy dithered photo.
Test cancellation mid-block, increased distance and a fresh tap after
failure. If any image is corrupt, rejected or stalls, disable Adaptive
pacing and retry with a fresh tap. Disable Fast for fully reliable writes.
