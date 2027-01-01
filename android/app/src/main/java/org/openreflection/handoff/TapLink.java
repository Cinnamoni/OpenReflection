// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.net.*;
import java.security.SecureRandom;
import java.util.Base64;
import javax.crypto.Cipher;
import javax.crypto.spec.*;

/** One NFC selection and an optional encrypted return of the accepted frame raster. */
final class TapLink {
    static final int PORT = 43873;
    static byte[] random(int size) {
        byte[] bytes = new byte[size];
        new SecureRandom().nextBytes(bytes);
        return bytes;
    }
    static String newKey() {
        return Base64.getUrlEncoder().withoutPadding().encodeToString(random(16));
    }
    static byte[] read(Socket s, int count) throws IOException {
        byte[] data = new byte[count];
        new DataInputStream(s.getInputStream()).readFully(data);
        return data;
    }
    private static byte[] crypt(String key, int mode, byte[] challenge, byte[] nonce, byte[] data) throws Exception {
        Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(mode, new SecretKeySpec(Base64.getUrlDecoder().decode(key), "AES"),
            new GCMParameterSpec(128, nonce));
        cipher.updateAAD(challenge);
        return cipher.doFinal(data);
    }
    static void send(Socket socket, String key, byte[] id) throws Exception {
        if (id.length != 6) throw new IOException();
        byte[] challenge = read(socket, 32), nonce = random(12);
        byte[] sealed = crypt(key, Cipher.ENCRYPT_MODE, challenge, nonce, id);
        socket.getOutputStream().write(nonce);
        socket.getOutputStream().write(sealed);
        if (socket.getInputStream().read() != 1) throw new IOException();
    }
    static byte[] receive(Socket socket, String key) throws Exception {
        return receive(socket, key, null);
    }

    // One random request ID per Windows send. A probe never selects a frame.
    static byte[] receive(Socket socket, String key, byte[] request) throws Exception {
        return receive(socket, key, request, false);
    }
    static byte[] receive(Socket socket, String key, byte[] request, boolean relay) throws Exception {
        byte[] challenge = random(32);
        if (request != null) System.arraycopy(new byte[]{79,82,80,49}, 0, challenge, 0, 4);
        socket.getOutputStream().write(challenge);
        byte[] nonce = read(socket, 12), body = read(socket, 22);
        byte[] id;
        try {
            id = crypt(key, Cipher.DECRYPT_MODE, challenge, nonce, body);
        } catch (javax.crypto.AEADBadTagException invalidTap) {
            if (request == null) throw invalidTap;
            byte[] probe = java.util.Arrays.copyOf(challenge, 34);
            probe[33] = 1;
            crypt(key, Cipher.DECRYPT_MODE, probe, nonce, body);
            // Bind the reply to the phone's fresh nonce to prevent replay.
            byte[] reply = java.util.Arrays.copyOf(challenge, 44);
            System.arraycopy(nonce, 0, reply, 32, 12);
            writeRecord(socket, key, reply, request);
            return null;
        }
        socket.getOutputStream().write(relay ? 3 : 1);
        return id;
    }

    interface Progress { void report(int percent) throws IOException; }

    // Bind the raster and ordered receipts to both peers’ challenges and the NFC tag.
    static void relay(Socket phone, String key, byte[] id, byte[] raster, Progress progress) throws Exception {
        if (raster.length != RASTER_BYTES) throw new IOException("Invalid frame size");
        phone.setSoTimeout(15000);
        byte[] aad = java.util.Arrays.copyOf(read(phone, 32), 75);
        byte[] session = random(32);
        phone.getOutputStream().write(session);
        System.arraycopy(session, 0, aad, 43, 32);
        System.arraycopy(id, 0, aad, 32, 6);
        aad[38] = 3;
        writeRecord(phone, key, aad, raster);
        long until = System.nanoTime() + 600_000_000_000L;
        for (int seq = 0; System.nanoTime() < until; seq++) {
            aad[38] = 4;
            java.nio.ByteBuffer.wrap(aad).putInt(39, seq);
            int value = readRecord(phone, key, aad, 1)[0];
            if (value == 100) return;
            if (value < -1 || value > 99) throw new IOException("Phone transfer failed");
            progress.report(value);
            aad[38] = 5;
            writeRecord(phone, key, aad, new byte[]{1});
        }
        throw new SocketTimeoutException();
    }

    // The legacy tap handshake is unchanged. Only a new phone requests a
    // return image. Bind it to a fresh phone challenge, with distinct AAD
    // domains for the image and receipt, separate from the 32-byte tap AAD.
    static final int RASTER_BYTES = 1200 * 1600 / 2;
    static final int BOTH = 1, RECENT = 2, PARTIAL = 3;
    static byte[] requestCopy(Socket phone) throws IOException {
        byte[] challenge = random(32);
        phone.getOutputStream().write(challenge);
        if (phone.getInputStream().read() != 2) throw new EOFException();
        return challenge;
    }
    static byte[] acceptCopy(Socket pc) throws IOException {
        byte[] challenge = read(pc, 32);
        pc.getOutputStream().write(2);
        return challenge;
    }
    private static byte[] context(byte[] challenge, int kind) {
        if (challenge.length != 32) throw new IllegalArgumentException();
        byte[] aad = java.util.Arrays.copyOf(challenge, 33);
        aad[32] = (byte)kind;
        return aad;
    }
    private static void writeRecord(Socket socket, String key, byte[] aad, byte[] data) throws Exception {
        byte[] nonce = random(12);
        byte[] sealed = crypt(key, Cipher.ENCRYPT_MODE, aad, nonce, data);
        socket.getOutputStream().write(nonce);
        socket.getOutputStream().write(sealed);
    }
    private static byte[] readRecord(Socket socket, String key, byte[] aad, int size) throws Exception {
        return crypt(key, Cipher.DECRYPT_MODE, aad, read(socket, 12), read(socket, size + 16));
    }
    static int sendAccepted(Socket pc, String key, byte[] challenge, byte[] raster) throws Exception {
        if (raster.length != RASTER_BYTES) throw new IOException("Invalid frame size");
        writeRecord(pc, key, context(challenge, 1), raster);
        return readRecord(pc, key, context(challenge, 2), 1)[0];
    }
    static byte[] readAccepted(Socket phone, String key, byte[] challenge) throws Exception {
        return readRecord(phone, key, context(challenge, 1), RASTER_BYTES);
    }
    static void receipt(Socket phone, String key, byte[] challenge, int saved) throws Exception {
        writeRecord(phone, key, context(challenge, 2), new byte[]{(byte)saved});
    }
}
