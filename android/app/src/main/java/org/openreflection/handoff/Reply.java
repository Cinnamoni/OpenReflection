// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.nio.ByteBuffer;
import java.util.Arrays;

final class Reply {
    private final ByteBuffer buffer = ByteBuffer.allocate(8192);
    private final boolean acknowledgement;
    private boolean closed;
    boolean eligible, success;

    Reply() { this(false); }
    Reply(boolean acknowledgement) { this.acknowledgement = acknowledgement; }

    void clear() {
        closed = true;
        Arrays.fill(buffer.array(), (byte)0);
    }

    String add(byte[] packet) {
        if (closed || packet == null || packet.length < 2 ||
            packet.length - 1 > buffer.remaining() || (packet[0] & 192) != 0) {
            clear();
            return "Invalid fragment";
        }
        buffer.put(packet, 1, packet.length - 1);
        if ((packet[0] & 32) != 0) return null;
        try {
            buffer.flip();
            return decode();
        } catch (RuntimeException invalid) {
            success = eligible = false;
            return "Malformed reply";
        } finally { clear(); }
    }

    private int length() {
        int n = buffer.get() & 255;
        if (n < 128) return n;
        if (n == 129) n = buffer.get() & 255;
        else if (n == 130) n = buffer.getShort() & 65535;
        else throw new IllegalArgumentException();
        if (n < 128) throw new IllegalArgumentException();
        return n;
    }

    private String decode() {
        if (buffer.get(0) == 5) {
            buffer.get();
            if (length() != buffer.remaining()) throw new IllegalArgumentException();
        }
        int code = -1, offset = -1, size = 0;
        StringBuilder shape = new StringBuilder();
        while (buffer.hasRemaining()) {
            int field = buffer.get() & 255;
            int n = length();
            if (n > buffer.remaining()) throw new IllegalArgumentException();
            if (shape.length() < 64) shape.append(' ').append(field).append('/').append(n);
            if (field == 3) {
                if (n != 2 || code >= 0) throw new IllegalArgumentException();
                code = buffer.getShort() & 65535;
                continue;
            }
            if (field == 4) {
                if (offset >= 0) throw new IllegalArgumentException();
                offset = buffer.position();
                size = n;
            }
            buffer.position(buffer.position() + n);
        }
        if (code < 0) return "No status";
        success = code == 0;
        String status = success ? "SUCCESS" : code == 5 ? "PERMISSION_ERROR" : code == 9 ? "ERROR_BUSY" : "ERROR";
        String text = (acknowledgement ? "Open authentication: " : "Session start: ") + status + " (" + code + ")" + shape;
        if (!acknowledgement && success && size > 0) {
            eligible = Info.eligible(buffer.array(), offset, size);
            text += "\n" + Info.describe(buffer.array(), offset, size);
        }
        return text;
    }
}
