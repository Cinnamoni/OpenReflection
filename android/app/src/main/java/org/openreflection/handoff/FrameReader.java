// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.app.Activity;
import android.nfc.*;

final class FrameReader {
    private FrameReader() {}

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
}
