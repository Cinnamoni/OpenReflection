// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.net.*;
import java.security.SecureRandom;
import java.util.Base64;
import javax.crypto.Cipher;
import javax.crypto.spec.*;

/** A single NFC selection. No pictures, filenames or frame commands on the LAN. */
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
        byte[] challenge = random(32);
        socket.getOutputStream().write(challenge);
        byte[] id = crypt(key, Cipher.DECRYPT_MODE, challenge, read(socket, 12), read(socket, 22));
        socket.getOutputStream().write(1);
        return id;
    }
}
