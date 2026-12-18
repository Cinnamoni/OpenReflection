// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.nio.ByteBuffer;
import java.time.LocalDateTime;

final class Init {
    private boolean started, ended;
    private int received, payloadSize;

    private ByteBuffer request(int operation, int size) {
        if (started) throw new IllegalStateException();
        started = true;
        ByteBuffer packet = ByteBuffer.allocate(size + 9);
        packet.put((byte)0).put((byte)5).put((byte)(size + 6));
        packet.putShort((short)0x0102).putShort((short)operation);
        return packet.put((byte)2).put((byte)size);
    }

    byte[] begin(byte[] identity, LocalDateTime clock) {
        if (identity == null || identity.length != 6) throw new IllegalStateException();
        ByteBuffer packet = request(1, clock == null ? 6 : 27).put(identity);
        if (clock != null) {
            int year = clock.getYear();
            if (year < 128 || year > 16383) throw new IllegalArgumentException();
            packet.putShort((short)0x0a11).putShort((short)0x0a0f);
            int[] components = {clock.getHour(), clock.getMinute(), clock.getSecond(),
                clock.getDayOfMonth(), clock.getDayOfWeek().getValue() % 7, clock.getMonthValue(), year};
            for (int i = 0; i < components.length; ++i) {
                packet.put((byte)((i + 1) << 3));
                int v = components[i];
                while (v > 127) {
                    packet.put((byte)(128 | v));
                    v >>>= 7;
                }
                packet.put((byte)v);
            }
            packet.putShort((short)0x1001);
        }
        return packet.array();
    }

    byte[] openRequest() { return request(2, 1).put((byte)2).array(); }
    void expectReply() { started = true; }

    boolean record(byte header, int size) {
        if (!started || ended || size < 2) throw new IllegalStateException("empty or unexpected reply");
        if (((header ^ received) & 7) != 0) throw new IllegalStateException("invalid sequence");
        received++;
        payloadSize += size - 1;
        ended = (header & 32) == 0;
        return ended;
    }

    String accept(byte header, int size) {
        try { return record(header, size) ? "Final reply, " + payloadSize + " payload bytes" : null; }
        catch (IllegalStateException invalid) { return invalid.getMessage(); }
    }
}
