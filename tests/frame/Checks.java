// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection;

import java.io.*;
import java.net.*;
import java.util.*;
import javax.crypto.*;

public class Checks {
  static byte[] h(String s) {
    return HexFormat.of().parseHex(s);
  }

  static void ok(boolean b) {
    if (!b) throw new AssertionError();
  }

  static void bad(Runnable r) {
    try {
      r.run();
      throw new AssertionError();
    } catch (IllegalArgumentException expected) {
    }
  }

  static final byte[] ID = h("0123456789ab"),
      START = h("050c0302000004060a0408032800"),
      OK = h("03020000");

  static class Bits {
    byte[] data;
    int p;

    int get(int n) {
      int v = 0;
      while (n-- > 0) {
        Wire.check(p < (data.length - 2) * 8);
        v = v * 2 + ((data[p / 8] >> (7 - p % 8)) & 1);
        p++;
      }
      return v;
    }

    byte[] decode(byte[] stream, int size) {
      data = stream;
      p = 0;
      byte[] raw = new byte[size];
      int i = 0;
      while (i < size) {
        if (get(1) == 1) raw[i++] = (byte) get(8);
        else {
          int d = get(11) + 1, n = get(4) + 1;
          Wire.check(d <= i && n >= 3 && i + n <= size);
          while (n-- > 0) {
            raw[i] = raw[i - d];
            i++;
          }
        }
      }
      Wire.check(get((8 - p % 8) % 8) == 0 && p / 8 == data.length - 2);
      Wire.check(Wire.crc(raw) == ((data[p / 8] & 255) * 256 + (data[p / 8 + 1] & 255)));
      return raw;
    }
  }

  static void codec() {
    ok(Wire.crc("123456789".getBytes()) == 0x2189);
    ok(Arrays.equals(Wire.encode(h("012356")), h("80c8eac06434")));
    ok(Arrays.equals(Wire.encode(new byte[4]), h("800001000000")));
    bad(() -> new Bits().decode(h("800001010000"), 4));
    byte[] raw = new byte[Wire.SIZE];
    Random r = new Random(7);
    int[] ink = {0, 1, 2, 3, 5, 6};
    for (int mode = 0; mode < 3; mode++) {
      for (int i = 0; i < raw.length; i++)
        raw[i] =
            (byte)
                (mode == 0
                    ? 0
                    : mode == 1
                        ? (i % 2 == 0 ? 18 : 53)
                        : ink[r.nextInt(6)] * 16 + ink[r.nextInt(6)]);
      Wire.validate(raw);
      ok(Arrays.equals(new Bits().decode(Wire.encode(raw), raw.length), raw));
    }
    raw[0] = 64;
    bad(() -> Wire.validate(raw));
    byte[] window = new byte[2051];
    window[0] = window[2048] = 1;
    ok(Arrays.equals(window, new Bits().decode(Wire.encode(window), 2051)));
  }

  static void compression() {
    // Fixed inputs measured against the single-candidate encoder on 56b1a4a.
    Random source = new Random(13);
    byte[] raster = new byte[Wire.SIZE];
    for (int i = 0; i < raster.length; i++) {
      int x = (2 * i) % 1200;
      int high = source.nextDouble() < x / 1200.0 ? 16 : 0;
      int low = source.nextDouble() < (x + 1) / 1200.0 ? 1 : 0;
      raster[i] = (byte) (high | low);
    }
    Wire.validate(raster);
    byte[] packed = Wire.encode(raster);
    ok(packed.length < 494318 * 4 / 5);
    ok(Arrays.equals(new Bits().decode(packed, raster.length), raster));
    ok(Arrays.equals(packed, Wire.encode(raster)));

    // Each strategy wins one fixture: legacy, greedy chain, lazy chain.
    for (int[] fixture : new int[][] {{306, 183}, {3, 174}, {1, 179}}) {
      Random random = new Random(fixture[0]);
      byte[] input = new byte[256];
      for (int i = 0; i < input.length; i++) input[i] = (byte) random.nextInt(4);
      byte[] encoded = Wire.encode(input);
      ok(encoded.length <= fixture[1]);
      ok(Arrays.equals(new Bits().decode(encoded, input.length), input));
    }

    // Exercise the ring wrap, maximum reference length and short tails.
    for (int size : new int[] {0, 1, 2, 3, 16, 17, 2047, 2048, 2049, 4097, 60001}) {
      byte[] input = new byte[size];
      source.nextBytes(input);
      for (int i = 2048; i < size; i++) input[i] = input[i - 2048];
      byte[] encoded = Wire.encode(input);
      ok(encoded.length <= size + (size + 7) / 8 + 2);
      ok(Arrays.equals(new Bits().decode(encoded, size), input));
    }
    Thread.currentThread().interrupt();
    try {
      Wire.encode(raster);
      throw new AssertionError("Interrupted compression continued");
    } catch (IllegalStateException expected) {
      ok(Thread.currentThread().isInterrupted());
    } finally {
      Thread.interrupted();
    }
  }

  static void format() {
    for (String prefix : new String[] {"", "02656e"}) {
      ok(
          Arrays.equals(
              ID,
              Wire.select(
                  new byte[][] {
                    new byte[0], "xxxxxxxxxxxx".getBytes(), h(prefix + "303132333435363738394142")
                  })));
    }
    ok(
        Arrays.equals(
            ID,
            Wire.select(
                new byte[][] {h("82656efffe300031003200330034003500360037003800390041004200")})));
    ok(!Wire.matches(ID, h("ab8967452301")) && Wire.matches(ID, h("0123456789ab00")));
    Calendar c = new GregorianCalendar(2026, 11, 30, 14, 5, 9);
    ok(
        Arrays.equals(
            Wire.start(ID, true, c),
            h("052101020001021b0123456789ab0a110a0f080e10051809201e2803300c38ea0f1001")));
    c.set(Calendar.DAY_OF_MONTH, 27);
    ok(Wire.start(ID, true, c)[27] == 0);
    ok(Arrays.equals(Wire.start(ID, false, c), h("050c0102000102060123456789ab")));
    for (String s :
        new String[] {
          "0302000003020000",
          "03020000048103",
          "0302000004020aff",
          "0302000004080a06080328002800",
          "050203020000"
        }) bad(() -> Wire.reply(h(s), true));
    ok("incompatible".equals(Wire.reply(OK, true)));
    ok("denied".equals(Wire.reply(h("03020005"), true)));
    ok("frame_busy".equals(Wire.reply(h("03020009"), true)));
    for (int n : new int[] {127, 128, 255, 256, 60000})
      ok(Wire.part(new byte[n], 0).length == n + (n < 128 ? 8 : n < 256 ? 9 : 10));
  }

  static class Peer implements Transfer.Port {
    byte[] packet;
    int calls, ends, percent = -1, seconds, uploads, count, seq;
    String result;
    Transfer t;
    boolean refuse, slow, fast;
    ByteArrayOutputStream msg = new ByteArrayOutputStream();

    Peer(int limit, int size, boolean fast) {
      this.fast = fast;
      t = new Transfer(this, limit, fast, new byte[size]);
    }

    public boolean write(byte[] data, boolean ack) {
      calls++;
      ok(packet == null);
      if (refuse) return false;
      if (!ack && slow) {
        slow = false;
        return false;
      }
      if (!ack) ok(fast && seq > 0 && seq % 8 != 7 && (data[0] & 32) != 0);
      packet = data;
      return true;
    }

    public void deadline(int n) {
      seconds = n;
    }

    void advanceTime(int n) {
      seconds -= n;
      if (seconds <= 0) t.end("timeout");
    }

    public void progress(String s, int pct) {
      ok(pct >= percent && pct < 100);
      percent = pct;
    }

    public void finish(String s) {
      ends++;
      result = s;
    }

    void run(int limit, String mode) {
      t.start(ID, mode.equals("clock"), Calendar.getInstance());
      while (result == null) {
        byte[] p = packet;
        packet = null;
        ok(p.length <= limit && (p[0] & 223) == seq % 8);
        seq++;
        msg.write(p, 1, p.length - 1);
        if ((p[0] & 32) != 0) {
          if (mode.equals("early")) t.receive(h("0003020000"));
          else t.completed(true);
          continue;
        }
        int op = msg.toByteArray()[5];
        if (op == 6) {
          uploads++;
          if (limit == 509 && msg.size() == 60010) ok(seq == 119 && p.length == 67 && p[0] == 6);
        }
        seq = 0;
        msg.reset();
        if (op == 10 && mode.equals("loss")) {
          t.end("lost");
          break;
        }
        if (op == 10 && mode.equals("silent")) {
          t.completed(true);
          advanceTime(30);
          break;
        }
        if (mode.equals("error")) {
          t.completed(false);
          break;
        }
        byte[] response = op == 1 ? START.clone() : OK;
        if (mode.equals("locked")) response[response.length - 1] = 1;
        if (mode.equals("local")) t.completed(true);
        t.receive(new byte[] {32, response[0], response[1]});
        byte[] tail = Arrays.copyOfRange(response, 1, response.length);
        tail[0] = 1;
        t.receive(tail);
        if (!mode.equals("local")) t.completed(true);
      }
      int finalCalls = calls;
      t.receive(h("0003020000"));
      t.completed(true);
      t.end("lost");
      ok(ends == 1 && calls == finalCalls);
    }
  }

  static void flow() {
    for (int limit : new int[] {20, 244, 509, 512})
      for (int size : new int[] {60000, 60001})
        for (String mode : new String[] {"local", "remote", "slow"}) {
          Peer p = new Peer(limit, size, !mode.equals("local"));
          p.slow = mode.equals("slow");
          p.run(limit, mode);
          ok(
              p.result.equals("accepted")
                  && p.uploads == (size == 60000 ? 1 : 2)
                  && p.percent == 99);
        }
    for (String mode :
        new String[] {"clock", "early", "error", "locked", "silent", "loss", "refuse"}) {
      Peer p = new Peer(20, 60001, false);
      p.refuse = mode.equals("refuse");
      p.run(20, mode);
      ok(!p.result.equals("accepted"));
      if (mode.equals("locked")) ok(p.uploads == 0);
    }
  }

  static final String QR = "openreflection:tap:1:192.168.1.3:AAAAAAAAAAAAAAAAAAAAAA";

  static class Server extends Socket {
    byte[] challenge = new byte[32];
    ByteArrayOutputStream b = new ByteArrayOutputStream();
    InputStream in = new ByteArrayInputStream(challenge);
    boolean bad, legacy;

    public void connect(SocketAddress a, int n) {}

    public void setSoTimeout(int n) {}

    public OutputStream getOutputStream() {
      return b;
    }

    public InputStream getInputStream() throws IOException {
      if (in.available() == 0)
        try {
          if (b.size() == 34) {
            byte[] bytes = b.toByteArray();
            ok(
                Arrays.equals(
                    ID,
                    Remote.crypt(
                        2,
                        new byte[16],
                        Arrays.copyOf(bytes, 12),
                        challenge,
                        Arrays.copyOfRange(bytes, 12, 34))));
            in = new ByteArrayInputStream(new byte[] {1});
          } else if (b.size() == 66) {
            byte[] aad = Arrays.copyOfRange(b.toByteArray(), 34, 67);
            aad[32] = 1;
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            out.write(2);
            Remote.send(out, new byte[16], aad, new byte[Wire.SIZE]);
            byte[] data = out.toByteArray();
            if (bad) data[data.length - 1] ^= 1;
            in =
                new ByteArrayInputStream(data) {
                  public int read(byte[] dst, int o, int len) {
                    return super.read(dst, o, Math.min(len, 317));
                  }
                };
          } else throw new AssertionError();
        } catch (Exception e) {
          throw new IOException(e);
        }
      return in;
    }
  }

  public static String relayPhone(SocketAddress pc, byte[] expected, int result, Runnable uploading) {
    Socket socket = new Socket() {
      @Override public void connect(SocketAddress ignored, int timeout) throws IOException {
        super.connect(pc, timeout);
      }
    };
    return Remote.exchange(socket, QR, ID, null, () -> {}, new Remote.Relay() {
      int step;
      public void start(byte[] raw) {
        ok(expected != null && Arrays.equals(raw, expected));
        step = 1;
      }
      public int status() {
        ok(step > 0);
        if (step++ == 1) return 42;
        uploading.run();
        return result;
      }
    });
  }

  static void lan() throws Exception {
    bad(() -> new Remote.Pair(QR.replace("192", "0192")));
    ok(Remote.exchange(new Server(), QR, ID, null).equals("selected"));
    for (boolean invalid : new boolean[] {true, false}) {
      Server s = new Server();
      s.bad = invalid;
      int[] count = {0};
      String result =
          Remote.exchange(
              s,
              QR,
              ID,
              raw -> {
                count[0]++;
                return 1;
              });
      ok(count[0] == (invalid ? 0 : 1) && result.equals(invalid ? "copy_unknown" : "saved"));
      if (!invalid) {
        byte[] data = s.b.toByteArray(), aad = Arrays.copyOfRange(data, 34, 67);
        aad[32] = 2;
        ok(
            data.length == 95
                && Remote.crypt(
                        2,
                        new byte[16],
                        Arrays.copyOfRange(data, 66, 78),
                        aad,
                        Arrays.copyOfRange(data, 78, 95))[0]
                    == 1);
      }
    }
  }

  // Simulated Android writes or a native helper with one completion per group.
  static class TimedPort implements Transfer.Port {
    final boolean groups;
    final byte[] image = new byte[600000];
    final Transfer transfer;
    long now;
    int requests, writes, reliable, block, fragment, position;
    String result;
    byte[] pending;

    TimedPort(boolean groups, boolean adaptive) {
      this.groups = groups;
      new Random(513).nextBytes(image);
      transfer = new Transfer(this, 509, true, image, adaptive);
    }

    public long nanos() { return now; }
    public void deadline(int seconds) { ok(seconds == 10 || seconds == 30); }
    public void progress(String phase, int percent) { ok(percent < 100); }
    public boolean batches() { return groups; }
    public void finish(String value) { ok(result == null); result = value; }

    void capture(byte[] data, boolean ack) {
      writes++;
      if (ack) reliable++;
      ok((data[0] & 7) == (fragment & 7));
      if (fragment == 0 || (data[0] & 32) == 0) ok(ack);
      if (block >= 2 && block < 12) {
        for (int i = fragment == 0 ? 11 : 1; i < data.length; i++)
          ok(data[i] == image[position++]);
      }
      fragment++;
      pending = data;
    }

    public boolean write(byte[] data, boolean ack) {
      ok(pending == null);
      requests++;
      capture(data, ack);
      return true;
    }

    public boolean writeGroup(byte[][] data) {
      ok(groups && pending == null && data.length >= 2 && data.length <= 4);
      requests++;
      for (byte[] packet : data) capture(packet, false);
      return true;
    }

    void run(boolean stall) {
      transfer.start(ID, false, Calendar.getInstance());
      while (result == null) {
        boolean last = (pending[0] & 32) == 0;
        pending = null;
        boolean delay = stall && block == 4 && fragment == 1;
        now += delay ? 300_000_000L : 1_000_000L;
        transfer.completed(true);
        if (delay) ok(transfer.pacing.interval == 8);
        if (last) {
          ok(pending == null);
          fragment = 0;
          block++;
          transfer.receive(block == 1 ? h("00050c0302000004060a0408032800") : h("0003020000"));
        }
      }
      ok("accepted".equals(result) && position == image.length && writes == 1193);
    }
  }

  static void pacing() {
    TimedPort fixed = new TimedPort(false, false);
    fixed.run(false);
    ok(fixed.reliable == 163 && fixed.requests == 1193);
    for (boolean groups : new boolean[] {false, true}) {
      TimedPort accelerated = new TimedPort(groups, true);
      accelerated.run(false);
      ok(accelerated.reliable == 68 && accelerated.transfer.pacing.peak == 32);
      System.out.println("Adaptive groups=" + groups + " requests=" + accelerated.requests
          + " acknowledged=" + accelerated.reliable + " writes=" + accelerated.writes);
      TimedPort slow = new TimedPort(groups, true);
      slow.run(true);
      ok(slow.transfer.pacing.backoffs > 0 && slow.reliable > accelerated.reliable);
    }
    Transfer.Pacing policy = new Transfer.Pacing();
    policy.confirmed(100000000, 100);
    ok(policy.interval == 16);
    policy.confirmed(160000000, 100);
    ok(policy.interval == 8 && policy.backoffs == 1);
    policy.confirmed(100000000, 100);
    ok(policy.interval == 8);
  }

  public static void main(String[] args) throws Exception {
    pacing();
    format();
    codec();
    compression();
    flow();
    lan();
    System.out.println("PASS: wire, raster, simulated GATT, phone handoff");
  }
}
