// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.app.Activity;
import android.nfc.*;
import android.nfc.tech.Ndef;
import java.io.IOException;
import java.util.function.Consumer;

final class FrameReader implements AutoCloseable {
    private final Activity activity;
    private final NfcAdapter adapter;
    private final TapGate gate = new TapGate();

    FrameReader(Activity activity) {
        this.activity = activity;
        adapter = NfcAdapter.getDefaultAdapter(activity);
    }

    void start(Consumer<byte[]> listener) {
        if (adapter == null || !adapter.isEnabled()) throw new IllegalStateException();
        int flags = NfcAdapter.FLAG_READER_NFC_A | NfcAdapter.FLAG_READER_NFC_B
                  | NfcAdapter.FLAG_READER_NO_PLATFORM_SOUNDS;
        adapter.enableReaderMode(activity, tag -> {
            if (!gate.enter()) return;
            byte[] id = read(tag);
            if (gate.complete(id != null)) listener.accept(id);
        }, flags, null);
    }

    private byte[] read(Tag tag) {
        try (Ndef ndef = Ndef.get(tag)) {
            if (ndef == null) return null;
            NdefMessage message = ndef.getCachedNdefMessage();
            if (message == null) {
                ndef.connect();
                message = ndef.getNdefMessage();
            }
            if (message != null) {
                for (NdefRecord record : message.getRecords()) {
                    byte[] id = Identity.read(record.getPayload());
                    if (id != null) return id;
                }
            }
        } catch (IOException | FormatException | RuntimeException ignored) {
            // A tag moved out of range. Allow a fresh tap.
        }
        return null;
    }

    // Suppress Android's default tag dispatch without reading NDEF or changing
    // the device-wide NFC setting. Reader mode is scoped to the foreground activity.
    static void suppress(Activity activity) {
        try {
            NfcAdapter adapter = NfcAdapter.getDefaultAdapter(activity);
            if (adapter == null) return;
            int flags = NfcAdapter.FLAG_READER_NFC_A | NfcAdapter.FLAG_READER_NFC_B
                      | NfcAdapter.FLAG_READER_NFC_F | NfcAdapter.FLAG_READER_NFC_V
                      | NfcAdapter.FLAG_READER_NFC_BARCODE
                      | NfcAdapter.FLAG_READER_SKIP_NDEF_CHECK
                      | NfcAdapter.FLAG_READER_NO_PLATFORM_SOUNDS;
            adapter.enableReaderMode(activity, tag -> {}, flags, null);
        } catch (RuntimeException ignored) {
            // NFC may be unavailable or the activity may no longer be resumed.
        }
    }

    static void restore(Activity activity) {
        try {
            NfcAdapter adapter = NfcAdapter.getDefaultAdapter(activity);
            if (adapter != null) adapter.disableReaderMode(activity);
        } catch (RuntimeException ignored) {}
    }

    void disarm() { gate.close(); }

    @Override public void close() {
        disarm();
        restore(activity);
    }
}
