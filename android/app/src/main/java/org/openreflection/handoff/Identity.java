// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.nio.charset.StandardCharsets;

final class Identity {
    static byte[] read(byte[] payload) {
        if (payload == null || payload.length == 0 || payload.length > 256) return null;
        int status = payload[0] & 255;
        int offset = 0;
        var charset = StandardCharsets.UTF_8;
        if ((status & 64) == 0 && (status & 63) > 0 && (status & 63) <= 8) {
            offset = 1 + (status & 63);
            if (offset >= payload.length) return null;
            if (!new String(payload, 1, offset - 1, StandardCharsets.US_ASCII).matches("[a-zA-Z-]+"))
                return null;
            if ((status & 128) != 0) charset = StandardCharsets.UTF_16;
        }
        String text = new String(payload, offset, payload.length - offset, charset).trim();
        if (!text.matches("[0-9A-Fa-f]{12}")) return null;
        long number = Long.parseLong(text, 16);
        byte[] address = new byte[6];
        for (int n = address.length; n > 0; number >>>= 8) address[--n] = (byte)number;
        return address;
    }

    static boolean matches(byte[] address, byte[] advertisement) {
        return address != null && address.length == 6 && advertisement != null &&
            advertisement.length >= 6 && java.util.Arrays.equals(address, java.util.Arrays.copyOf(advertisement, 6));
    }
}
