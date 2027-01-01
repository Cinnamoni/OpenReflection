// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection;

import java.io.*;
import java.net.*;
import java.security.*;
import java.util.*;
import javax.crypto.*;
import javax.crypto.spec.*;

public final class Remote {
  private Remote() {}

  public interface Save {
    int save(byte[] raster) throws Exception;
  }

  private static final SecureRandom RNG = new SecureRandom();

  private static byte[] random(int n) {
    byte[] b = new byte[n];
    RNG.nextBytes(b);
    return b;
  }

  public static void validatePairing(String qr) { new Pair(qr); }

  static final class Pair {
    final byte[] ip = new byte[4], key;

    Pair(String qr) {
      String[] fields = qr.split(":", -1);
      Wire.check(
          fields.length == 5 && qr.startsWith("openreflection:tap:1:") && fields[4].length() == 22);
      String[] parts = fields[3].split("[.]", -1);
      Wire.check(parts.length == 4);
      for (int i = 0; i < 4; i++) {
        int n = Integer.parseInt(parts[i]);
        Wire.check(n >= 0 && n < 256 && Integer.toString(n).equals(parts[i]));
        ip[i] = (byte) n;
      }
      int a = ip[0] & 255, b = ip[1] & 255;
      Wire.check(a == 10 || a == 172 && b >= 16 && b <= 31 || a == 192 && b == 168);
      key = Base64.getUrlDecoder().decode(fields[4]);
      Wire.check(
          key.length == 16
              && Base64.getUrlEncoder().withoutPadding().encodeToString(key).equals(fields[4]));
    }
  }

  static byte[] crypt(int mode, byte[] key, byte[] nonce, byte[] aad, byte[] data)
      throws GeneralSecurityException {
    Cipher c = Cipher.getInstance("AES/GCM/NoPadding");
    c.init(mode, new SecretKeySpec(key, "AES"), new GCMParameterSpec(128, nonce));
    c.updateAAD(aad);
    return c.doFinal(data);
  }

  static void send(OutputStream out, byte[] key, byte[] aad, byte[] data) throws Exception {
    byte[] iv = random(12);
    byte[] body = crypt(Cipher.ENCRYPT_MODE, key, iv, aad, data);
    out.write(iv);
    out.write(body);
    out.flush();
  }

  static byte[] read(Socket s, int n, long until) throws Exception {
    byte[] data = new byte[n];
    int p = 0;
    while (p < n) {
      long left = until - System.nanoTime();
      if (left <= 0) throw new SocketTimeoutException();
      s.setSoTimeout((int) Math.max(1, left / 1000000));
      int count = s.getInputStream().read(data, p, n - p);
      if (count < 0) throw new EOFException();
      p += count;
    }
    return data;
  }

  public static String pendingTap(String qr) {
    try (Socket socket = new Socket()) {
      Pair pair = new Pair(qr);
      socket.connect(new InetSocketAddress(InetAddress.getByAddress(pair.ip), 43873), 650);
      return probe(socket, pair.key);
    } catch (Exception offline) {
      return null;
    }
  }

  static String probe(Socket socket, byte[] key) throws Exception {
    long until = System.nanoTime() + 1200000000L;
    byte[] challenge = read(socket, 32, until);
    if (!Arrays.equals(Arrays.copyOf(challenge, 4), new byte[] {79, 82, 80, 49})) return null;
    byte[] aad = Arrays.copyOf(challenge, 34);
    aad[33] = 1;
    byte[] nonce = random(12);
    OutputStream out = socket.getOutputStream();
    out.write(nonce);
    out.write(crypt(Cipher.ENCRYPT_MODE, key, nonce, aad, new byte[6]));
    out.flush();
    byte[] reply = Arrays.copyOf(challenge, 44);
    System.arraycopy(nonce, 0, reply, 32, 12);
    byte[] request = crypt(Cipher.DECRYPT_MODE, key, read(socket, 12, until), reply,
        read(socket, 32, until));
    return Base64.getUrlEncoder().withoutPadding().encodeToString(request);
  }

  static String exchange(Socket socket, String qr, byte[] id, Save save) {
    return exchange(socket, qr, id, save, () -> {});
  }

  static String exchange(Socket socket, String qr, byte[] id, Save save, Runnable waiting) {
    return exchange(socket, qr, id, save, waiting, null);
  }

  interface Relay {
    void start(byte[] raw);
    int status() throws InterruptedException;
  }

  private static String relay(Socket s, byte[] key, byte[] id, Relay phone) throws Exception {
    OutputStream out = s.getOutputStream();
    byte[] challenge = random(32);
    out.write(challenge);
    out.flush();
    byte[] aad = Arrays.copyOf(challenge, 75);
    System.arraycopy(id, 0, aad, 32, 6);
    aad[38] = 3;
    long until = System.nanoTime() + 15_000_000_000L;
    System.arraycopy(read(s, 32, until), 0, aad, 43, 32);
    byte[] raw = crypt(Cipher.DECRYPT_MODE, key, read(s, 12, until), aad, read(s, Wire.SIZE + 16, until));
    Wire.validate(raw);
    phone.start(raw);
    long end = System.nanoTime() + 600_000_000_000L;
    for (int seq = 0; System.nanoTime() < end; seq++) {
      int value = phone.status();
      aad[38] = 4;
      java.nio.ByteBuffer.wrap(aad).putInt(39, seq);
      send(out, key, aad, new byte[]{(byte)value});
      if (value == 100) return "accepted";
      if (value < -1) return "relay_failed";
      aad[38] = 5;
      until = System.nanoTime() + 5_000_000_000L;
      Wire.check(crypt(Cipher.DECRYPT_MODE, key, read(s, 12, until), aad, read(s, 17, until))[0] == 1);
    }
    return "relay_failed";
  }

  static String exchange(Socket socket, String qr, byte[] id, Save save, Runnable waiting, Relay phone) {
    boolean selected = false;
    try (Socket s = socket) {
      Pair pair = new Pair(qr);
      Wire.check(id.length == 6);
      s.connect(new InetSocketAddress(InetAddress.getByAddress(pair.ip), 43873), 3000);
      OutputStream out = s.getOutputStream();
      long until = System.nanoTime() + 4000000000L;
      send(out, pair.key, read(s, 32, until), id);
      int route = read(s, 1, until)[0];
      if (route == 3 && phone != null) return relay(s, pair.key, id, phone);
      Wire.check(route == 1);
      selected = true;
      if (save == null) return "selected";
      byte[] challenge = random(32);
      out.write(challenge);
      out.flush();
      Wire.check(read(s, 1, System.nanoTime() + 4000000000L)[0] == 2);
      waiting.run();
      byte[] aad = Arrays.copyOf(challenge, 33);
      aad[32] = 1;
      long deadline = System.nanoTime() + 600000000000L;
      byte[] iv = read(s, 12, deadline);
      byte[] raw = crypt(Cipher.DECRYPT_MODE, pair.key, iv, aad, read(s, Wire.SIZE + 16, deadline));
      Wire.validate(raw);
      if (Thread.currentThread().isInterrupted() || s.isClosed()) return "cancelled";
      int code;
      try {
        code = save.save(raw);
        Wire.check(code >= 1 && code <= 3);
      } catch (Exception failed) {
        return "save_failed";
      }
      aad[32] = 2;
      // Losing the receipt cannot undo an already completed local save.
      try { send(out, pair.key, aad, new byte[] {(byte) code}); }
      catch (IOException lostReceipt) { /* PC reports an unconfirmed copy. */ }
      return new String[] {"", "saved", "recent", "sent_failed"}[code];
    } catch (Exception ex) {
      return selected ? "copy_unknown" : "handoff_failed";
    }
  }
}
