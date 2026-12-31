// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection;

import java.io.*;
import java.nio.charset.*;
import java.util.*;

final class Wire {
  static final int SIZE = 960000;

  static void check(boolean b) {
    if (!b) throw new IllegalArgumentException();
  }

  static byte[] select(byte[][] records) {
    for (byte[] p : records) {
      if (p == null || p.length == 0 || p.length > 256) continue;
      int n = p[0] & 63, off = 0;
      Charset cs = StandardCharsets.UTF_8;
      if ((p[0] & 64) == 0 && n >= 1 && n <= 8) {
        off = n + 1;
        if (off >= p.length
            || !new String(p, 1, n, StandardCharsets.US_ASCII).matches("[a-zA-Z-]+")) continue;
        if (p[0] < 0) cs = StandardCharsets.UTF_16;
      }
      String s = new String(p, off, p.length - off, cs).replaceAll("^\\s+|\\s+$", "");
      if (s.matches("[a-fA-F0-9]{12}")) {
        byte[] id = new byte[6];
        for (int i = 0; i < 6; i++)
          id[i] = (byte) Integer.parseInt(s.substring(2 * i, 2 * i + 2), 16);
        return id;
      }
    }
    return null;
  }

  static boolean matches(byte[] id, byte[] v) {
    if (v == null || v.length < 6) return false;
    for (int i = 0; i < 6; i++) if (id[i] != v[i]) return false;
    return true;
  }

  static byte[] start(byte[] id, boolean extended, Calendar c) {
    ByteArrayOutputStream b = new ByteArrayOutputStream();
    for (int x : new int[] {5, extended ? 33 : 12, 1, 2, 0, 1, 2, extended ? 27 : 6}) b.write(x);
    b.write(id, 0, 6);
    if (extended) {
      int y = c.get(Calendar.YEAR);
      check(y >= 128 && y <= 16383);
      for (int x :
          new int[] {
            10,
            17,
            10,
            15,
            8,
            c.get(Calendar.HOUR_OF_DAY),
            16,
            c.get(Calendar.MINUTE),
            24,
            c.get(Calendar.SECOND),
            32,
            c.get(Calendar.DAY_OF_MONTH),
            40,
            c.get(Calendar.DAY_OF_WEEK) - 1,
            48,
            c.get(Calendar.MONTH) + 1,
            56,
            128 | (y & 127),
            y >> 7,
            16,
            1
          }) b.write(x);
    }
    return b.toByteArray();
  }

  static void validate(byte[] raw) {
    check(raw.length == SIZE);
    for (byte v : raw) check((111 & (1 << ((v & 255) >> 4))) != 0 && (111 & (1 << (v & 15))) != 0);
  }

  static int crc(byte[] raw) {
    int x = 0;
    for (byte v : raw) {
      x ^= v & 255;
      for (int i = 0; i < 8; i++) x = (x >>> 1) ^ ((x & 1) == 1 ? 0x8408 : 0);
    }
    return x;
  }

  static byte[] encode(byte[] raw) {
    int[] last = new int[65536];
    Arrays.fill(last, -2049);
    ByteArrayOutputStream b = new ByteArrayOutputStream();
    int bits = 0, count = 0;
    for (int i = 0; i < raw.length; ) {
      if ((i & 4095) == 0 && Thread.currentThread().isInterrupted())
        throw new IllegalStateException();
      int n = 0, d = 0;
      if (i + 2 < raw.length) {
        int hash = (raw[i] * 1291 + raw[i + 1] * 37 + raw[i + 2]) & 65535;
        int j = last[hash];
        last[hash] = i;
        d = i - j;
        if (d <= 2048) while (n < 16 && i + n < raw.length && raw[j + n] == raw[i + n]) n++;
      }
      if (n >= 3) {
        bits = (bits << 16) | ((d - 1) << 4) | (n - 1);
        count += 16;
        i += n;
      } else {
        bits = (bits << 9) | 256 | (raw[i++] & 255);
        count += 9;
      }
      while (count >= 8) {
        count -= 8;
        b.write(bits >>> count);
      }
    }
    if (count > 0) b.write(bits << (8 - count));
    int c = crc(raw);
    b.write(c >> 8);
    b.write(c);
    return b.toByteArray();
  }

  static byte[] part(byte[] data, int offset) {
    int n = Math.min(60000, data.length - offset);
    check(n > 0);
    int header = n > 255 ? 10 : n > 127 ? 9 : 8;
    byte[] block = Arrays.copyOf(PART_PREFIX, header + n);
    if (header == 10) {
      block[7] = (byte) 130;
      block[8] = (byte) (n >> 8);
    } else if (header == 9) block[7] = (byte) 129;
    block[header - 1] = (byte) n;
    System.arraycopy(data, offset, block, header, n);
    return block;
  }

  private static final byte[] PART_PREFIX = {5, 4, 1, 2, 0, 6, 6};

  static final class Reader {
    final byte[] a;
    int p;

    Reader(byte[] a) {
      this.a = a;
    }

    int left() {
      return a.length - p;
    }

    int get() {
      check(left() > 0);
      return a[p++] & 255;
    }

    byte[] take(long n) {
      check(n >= 0 && n <= left());
      int s = p;
      p += (int) n;
      return Arrays.copyOfRange(a, s, p);
    }

    int len() {
      int x = get();
      if (x < 128) return x;
      check(x == 129 || x == 130);
      int n = x == 129 ? get() : get() * 256 + get();
      check(n >= 128);
      return n;
    }

    long var() {
      long v = 0;
      for (int shift = 0; shift <= 63; shift += 7) {
        int x = get();
        check(shift < 63 || x <= 1);
        v |= (long) (x & 127) << shift;
        if (x < 128) return v;
      }
      throw new IllegalArgumentException();
    }

    boolean eligible(boolean root) {
      int mask = 0;
      boolean ok = true;
      while (left() > 0) {
        long k = var();
        check(k >= 8 && k <= 0xffffffffL);
        int f = (int) (k >>> 3), t = (int) k & 7;
        if (f == 1 || f == 5 || f == 9) {
          check((mask & (1 << f)) == 0);
          mask |= 1 << f;
        }
        long v = -1;
        byte[] value = null;
        switch (t) {
          case 0:
            v = var();
            break;
          case 1:
            take(8);
            break;
          case 2:
            value = take(var());
            break;
          case 5:
            take(4);
            break;
          default:
            throw new IllegalArgumentException();
        }
        if (root && f == 1) ok &= t == 2 && new Reader(value).eligible(false);
        if (!root && (f == 1 || f == 5 || f == 9)) ok &= t == 0 && v == (f == 5 ? 0 : 3);
      }
      return ok && (mask & 2) != 0 && (root || (mask & 32) != 0);
    }
  }

  static String reply(byte[] bytes, boolean initial) {
    Reader r = new Reader(bytes);
    check(bytes.length > 0);
    if (bytes[0] == 5) {
      r.get();
      check(r.len() == r.left());
    }
    int status = -1;
    byte[] info = null;
    while (r.left() > 0) {
      int tag = r.get();
      byte[] v = r.take(r.len());
      if (tag == 3) {
        check(status == -1 && v.length == 2);
        status = (v[0] & 255) * 256 + (v[1] & 255);
      }
      if (tag == 4) {
        check(info == null);
        info = v;
      }
    }
    check(status >= 0);
    if (status != 0) return status == 5 ? "denied" : status == 9 ? "frame_busy" : "refused";
    if (initial && (info == null || !new Reader(info).eligible(true))) return "incompatible";
    return null;
  }
}
