// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection;

import java.io.*;
import java.util.*;

public final class WindowsRadioChecks {
    private static final byte[] ID = hex("0123456789ab");
    private static final byte[] ELIGIBLE = hex("00050c0302000004060a0408032800");
    private static final byte[] OK = hex("0003020000");
    private static final byte[] OPEN = hex("00050701020002020102");
    private static final byte[] START = hex("00050c0102000102060123456789ab");
    private static final byte[] COMMIT = hex("0005040102000a");

    private static byte[] hex(String s) { return HexFormat.of().parseHex(s); }
    private static void check(boolean valid, String reason) {
        if (!valid) throw new AssertionError(reason);
    }
    private static void event(DataOutputStream stream, byte[] bytes) throws IOException {
        stream.writeShort(bytes.length);
        stream.write(bytes);
    }
    private static void hello(DataOutputStream stream, int limit, int clock) throws IOException {
        stream.writeShort(limit);
        stream.writeByte(clock);
    }
    private static void completion(DataOutputStream stream) throws IOException { stream.writeShort(0); }
    private static byte[] run(byte[] incoming, byte[] image, boolean accepted, boolean fast) throws Exception {
        ByteArrayOutputStream outgoing = new ByteArrayOutputStream();
        ArrayList<Integer> deadlines = new ArrayList<>();
        int[] lastProgress = {-1};
        int[] reports = {0};
        boolean success = false;
        try {
            String stats = WindowsRadio.exchange(new DataInputStream(new ByteArrayInputStream(incoming)),
                new DataOutputStream(outgoing), ID, image, fast, deadlines::add,
                (percent, bytes, elapsed) -> {
                    check(percent >= lastProgress[0] && percent < 100, "nonterminal progress");
                    check(bytes >= 0 && elapsed >= 0, "invalid metrics");
                    lastProgress[0] = percent;
                    check(++reports[0] <= 101, "duplicate progress traffic");
                });
            check(stats.contains("reliable writes"), "metrics");
            check(stats.contains("packet limit") && stats.contains("setup"), "link diagnostics");
            success = true;
        } catch (IOException expected) {
            if (accepted) throw expected;
        }
        check(success == accepted, "acceptance mismatch");
        check(!deadlines.isEmpty() && deadlines.get(0) == 60, "discovery deadline");
        for (int i = 1; i < deadlines.size(); i++)
            check(deadlines.get(i) == 10 || deadlines.get(i) == 30, "command deadline");
        return outgoing.toByteArray();
    }
    private static byte[] receive(DataInputStream in) throws IOException {
        int n = in.readUnsignedShort();
        byte[] b = in.readNBytes(n);
        check(b.length == n, "short outgoing packet");
        return b;
    }
    private static byte[] part(byte[] image, int start, int n) throws IOException {
        ByteArrayOutputStream raw = new ByteArrayOutputStream();
        raw.write(hex("05040102000606"));
        if (n > 255) { raw.write(0x82); raw.write(n >> 8); }
        else if (n >= 128) raw.write(0x81);
        raw.write(n);
        raw.write(image, start, n);
        return raw.toByteArray();
    }
    private static void success(int limit, int length, boolean fast, boolean supported) throws Exception {
        byte[] image = new byte[length];
        new Random(length).nextBytes(image);
        ByteArrayOutputStream incoming = new ByteArrayOutputStream();
        DataOutputStream scripted = new DataOutputStream(incoming);
        hello(scripted, limit | (supported ? 0x8000 : 0), 0);
        event(scripted, hex("20050c030200"));
        event(scripted, hex("010004060a0408032800"));
        completion(scripted);
        completion(scripted);
        event(scripted, OK);
        for (int at = 0; at < length; at += 60000) {
            byte[] part = part(image, at, Math.min(60000, length - at));
            for (int p = 0; p < part.length; p += limit - 1) completion(scripted);
            event(scripted, OK);
        }
        event(scripted, OK);
        completion(scripted);
        byte[] output = run(incoming.toByteArray(), image, true, fast);
        DataInputStream actual = new DataInputStream(new ByteArrayInputStream(output));
        check(Arrays.equals(ID, actual.readNBytes(6)), "selection reversed or altered");
        check(Arrays.equals(START, receive(actual)), "start command");
        check(Arrays.equals(OPEN, receive(actual)), "open command");
        for (int at = 0; at < length; at += 60000) {
            byte[] body = part(image, at, Math.min(60000, length - at));
            for (int fragment = 0, p = 0; p < body.length; fragment++) {
                int n = Math.min(limit - 1, body.length - p);
                int size = actual.readUnsignedShort();
                boolean expectedFast = fast && supported && fragment != 0 &&
                    p+n < body.length && fragment % 8 != 7;
                check(((size & 0x8000) != 0) == expectedFast, "wrong write pacing");
                byte[] packet = actual.readNBytes(size & 0x7fff);
                check(packet.length == n + 1, "wrong fragment size");
                check((packet[0] & 255) == ((fragment % 8) | (p + n < body.length ? 32 : 0)), "fragment header");
                check(Arrays.equals(Arrays.copyOfRange(body, p, p+n), Arrays.copyOfRange(packet, 1, packet.length)),
                    "image payload changed");
                p += n;
            }
        }
        check(Arrays.equals(COMMIT, receive(actual)), "commit command");
        check(actual.read() == -1, "extra write after acceptance");
    }

    private static void failure(int limit, int clock, byte[] reply, boolean written, int expectedWrites) throws Exception {
        ByteArrayOutputStream bytes = new ByteArrayOutputStream();
        DataOutputStream scripted = new DataOutputStream(bytes);
        hello(scripted, limit, clock);
        if (written) completion(scripted);
        if (reply != null) event(scripted, reply);
        byte[] sent = run(bytes.toByteArray(), new byte[60001], false, false);
        DataInputStream actual = new DataInputStream(new ByteArrayInputStream(sent));
        check(Arrays.equals(ID, actual.readNBytes(6)), "selection");
        for (int i = 0; i < expectedWrites; i++) receive(actual);
        check(actual.read() == -1, "unexpected write after failure");
    }
    private static void interruptedCommit() throws Exception {
        ByteArrayOutputStream bytes = new ByteArrayOutputStream();
        DataOutputStream scripted = new DataOutputStream(bytes);
        hello(scripted, 244, 0);
        for (int i = 0; i < 3; i++) {
            completion(scripted);
            event(scripted, i == 0 ? ELIGIBLE : OK);
        }
        completion(scripted);
        run(bytes.toByteArray(), new byte[]{1}, false, false);
    }
    private static void grouped(boolean interrupt, boolean earlyReply) throws Exception {
        byte[] image = new byte[5000];
        new Random(732).nextBytes(image);
        var bytes = new ByteArrayOutputStream();
        var input = new DataOutputStream(bytes);
        hello(input, 509 | 0xc000, 0);
        completion(input);
        event(input, ELIGIBLE);
        completion(input);
        event(input, OK);
        completion(input); // first reliable fragment
        if (earlyReply) event(input, OK);
        if (!interrupt) {
            // 10 fragments: first, four, two, eighth, ninth, last.
            for (int i = 0; i < 5; i++) completion(input);
            event(input, OK);
            completion(input);
            event(input, OK);
        }
        var output = new ByteArrayOutputStream();
        try {
            String stats = WindowsRadio.exchange(new DataInputStream(new ByteArrayInputStream(bytes.toByteArray())),
                new DataOutputStream(output), ID, image, true, seconds -> {}, (p,b,t) -> {}, true);
            check(!interrupt && !earlyReply, "accepted incomplete group");
            check(stats.contains("6 reliable writes") && stats.contains("7 fast writes")
                && stats.contains("groups 2"), "group accounting");
        } catch (IOException e) {
            if (!interrupt && !earlyReply) throw e;
        }
        var actual = new DataInputStream(new ByteArrayInputStream(output.toByteArray()));
        check(Arrays.equals(ID, actual.readNBytes(6)), "selection");
        check(Arrays.equals(START, receive(actual)) && Arrays.equals(OPEN, receive(actual)), "control");
        var body = new ByteArrayOutputStream();
        for (int i = 0; i < 10;) {
            int word = actual.readUnsignedShort();
            boolean batch = (word & 0x4000) != 0;
            int count = batch ? word & 0x3fff : 1;
            check(count == (i == 1 ? 4 : i == 5 ? 2 : 1), "group length");
            for (int k = 0; k < count; k++, i++) {
                check(((word & 0x8000) != 0) == (i != 0 && i != 7 && i != 9), "boundary pacing");
                byte[] packet = batch ? receive(actual) : actual.readNBytes(word & 0x7fff);
                check(packet[0] == ((i & 7) | (i == 9 ? 0 : 32)), "sequence wrap");
                body.write(packet, 1, packet.length - 1);
            }
            if ((interrupt || earlyReply) && i == 5) {
                check(actual.read() == -1, "uncertain group replayed");
                return;
            }
        }
        check(Arrays.equals(body.toByteArray(), part(image, 0, image.length)), "grouped bytes");
        check(Arrays.equals(COMMIT, receive(actual)) && actual.read() == -1, "group commit");
    }

    public static void main(String[] args) throws Exception {
        grouped(false, false);
        grouped(true, false);
        grouped(false, true);
        for (int limit : new int[]{20,244,509,512})
            for (int length : new int[]{127,128,255,256,60000,60001}) success(limit, length, false, true);
        success(509,60001,true,true);
        success(509,60001,true,false);
        failure(20, 1, null, false, 0);
        failure(19, 0, null, false, 0);
        failure(513, 0, null, false, 0);
        failure(244, 2, null, false, 0);
        failure(244, 0, hex("0003020005"), true, 1);
        failure(244, 0, hex("0003020009"), true, 1);
        failure(244, 0, hex("00050c0302000004060a0408032801"), true, 1);
        failure(244, 0, OK, true, 1);
        failure(244, 0, hex("0103020000"), true, 1);
        failure(244, 0, null, true, 1);
        failure(244, 0, ELIGIBLE, false, 1);
        interruptedCommit();
        System.out.println("Windows radio: protocol fixtures, packet boundaries, reliable/fast writes and failure paths passed");
    }
}
