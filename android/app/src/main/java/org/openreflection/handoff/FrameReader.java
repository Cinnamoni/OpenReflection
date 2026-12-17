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

    @Override public void close() {
        gate.close();
        try { if (adapter != null) adapter.disableReaderMode(activity); }
        catch (RuntimeException ignored) {}
    }
}
