// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.nio.ByteBuffer;
import java.util.HashMap;
import java.util.Map;

/** Explicitly parse just the nested records that are needed. Never log arbitrary bytes. */
final class Info {
    private final Map<Integer,Long> values = new HashMap<>();
    private final Map<Integer,ByteBuffer> blocks = new HashMap<>();

    private static long integer(ByteBuffer in) {
        long value = 0;
        for (int shift = 0; shift <= 63; shift += 7) {
            int next = in.get() & 255;
            if (shift == 63 && next > 1) break;
            value |= (long)(next & 127) << shift;
            if (next < 128) return value;
        }
        throw new IllegalArgumentException();
    }

    private Info(ByteBuffer in) {
        while (in.hasRemaining()) {
            long key = integer(in);
            if (key < 8 || key > 0xffffffffL) throw new IllegalArgumentException();
            int id = (int)(key >>> 3);
            int wire = (int)key & 7;
            if (id == 1 || id == 5 || id == 9) {
                if (values.containsKey(id) || blocks.containsKey(id)) throw new IllegalArgumentException();
            }
            if (wire == 0) {
                values.put(id, integer(in));
                continue;
            }
            int length;
            switch (wire) {
                case 1: length = 8; break;
                case 2: length = Math.toIntExact(integer(in)); break;
                case 5: length = 4; break;
                default: throw new IllegalArgumentException();
            }
            if (length < 0 || length > in.remaining()) throw new IllegalArgumentException();
            ByteBuffer part = in.slice();
            part.limit(length);
            blocks.put(id, part);
            in.position(in.position() + length);
        }
    }

    private static Info device(byte[] bytes, int start, int size) {
        Info root = new Info(ByteBuffer.wrap(bytes, start, size));
        ByteBuffer body = root.blocks.get(1);
        if (body == null) throw new IllegalArgumentException();
        return new Info(body);
    }

    static boolean eligible(byte[] bytes, int start, int size) {
        try {
            Info info = device(bytes, start, size);
            return Long.valueOf(3).equals(info.values.get(1)) &&
                Long.valueOf(0).equals(info.values.get(5)) &&
                !info.blocks.containsKey(9) && info.values.getOrDefault(9, 3L) == 3L;
        } catch (RuntimeException invalid) { return false; }
    }

    private String version(int field) {
        if (!blocks.containsKey(field)) return "not supplied";
        Info v = new Info(blocks.get(field));
        return v.values.get(1) + "." + v.values.get(2) + "." + v.values.get(3);
    }

    static String describe(byte[] bytes, int start, int size) {
        try {
            Info d = device(bytes, start, size);
            String report = "Frame firmware: " + d.version(3) + "\nBootloader: " + d.version(4);
            if (d.values.containsKey(15)) report += "\nPanel code: " + d.values.get(15);
            if (d.blocks.containsKey(7)) {
                Long level = new Info(d.blocks.get(7)).values.get(2);
                if (level != null && level >= 0 && level <= 100) report += "\nBattery: " + level + "%";
            }
            return report;
        } catch (RuntimeException invalid) { return "Device information format unrecognized"; }
    }
}
