# Sending one image to a Reflection Frame

OpenReflection uses Android's NFC reader and Bluetooth Low Energy APIs. The new transport is licensed under [GPL-3.0-only](../LICENSE). It has no vendor SDK dependency. The project learned protocol details through earlier interoperability work involving the official application and experiments with a 13.3-inch frame. Version 1.00 rewrites the protocol helpers using the project’s existing tests and known behaviour. See [interoperability](../INTEROPERABILITY.md) for the limits of this work.

## From tap to refresh

1. Both the Flutter host and Classic Studio call [FrameTransfer](../android/app/src/main/java/org/openreflection/handoff/FrameTransfer.java). Each attempt owns its callbacks. Cancelling an attempt invalidates its pending events.
2. [FrameReader](../android/app/src/main/java/org/openreflection/handoff/FrameReader.java) reads an NDEF record. The phone vibrates on a valid tap. Reader mode stays active during the transfer so a second tap cannot start another upload.
3. The app connects to a matching Bluetooth advertisement, negotiates a packet size and subscribes to frame replies. The transfer log omits tag IDs, Bluetooth addresses and image bytes.
4. [UploadSession](../android/app/src/main/java/org/openreflection/handoff/UploadSession.java) checks the frame's eligibility and requires a successful open-mode response before sending pixels. Identity, Init, Info, Reply and Photo implement the wire format. Each part needs both the final write callback and the frame reply, in either order.
5. The app reports 100% only after the frame accepts the final command. It then disconnects to let the panel refresh. Acceptance does not verify the displayed picture.

## Verification

[UploadSessionCheck](../tests/UploadSessionCheck.java) uses synthetic data. Run the Java checks with assertions enabled. They cover two packet sizes, multipart transfers, fragmented replies, permission refusal, duplicate writes and cancellation. These checks do not exercise Android radio drivers.

The revised transport needs physical testing. On a compatible frame, grant Nearby devices access, tap once and move the phone away. Check that the frame refreshes after disconnect. Repeat with fast transfers disabled. Cancel during a transfer and verify that a new tap starts a separate upload. Check both editors.
