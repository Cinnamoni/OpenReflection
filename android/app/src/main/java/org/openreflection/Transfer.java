// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection;

import java.io.*;
import java.util.*;

final class Transfer {
  interface Port {
    boolean write(byte[] packet, boolean acknowledged);

    // One completion per group. Only Windows can negotiate this pipe extension.
    default boolean batches() { return false; }
    default boolean writeGroup(byte[][] packets) { return false; }
    default long nanos() { return System.nanoTime(); }

    void deadline(int seconds);

    void progress(String phase, int percent);

    void finish(String result);
  }

  private static final String[] PHASES = {"start", "open", "upload", "commit"};
  // A successful block reply is the only signal allowed to expand the window.
  // Slow completions shrink it immediately, without replaying any submitted write.
  static final class Pacing {
    int interval = 8, peak = 8, backoffs;
    private int cooldown;
    private long reference;

    void slow() {
      interval = 8;
      cooldown = 2;
      reference = 0;
      backoffs++;
    }

    void confirmed(long nanos, int fragments) {
      if (fragments < 32) return;
      long average = Math.max(1, nanos / fragments);
      if (reference > 0 && average > reference * 3 / 2) {
        slow();
        return;
      }
      reference = average;
      if (cooldown > 0) cooldown--;
      else interval = Math.min(32, interval * 2);
      peak = Math.max(peak, interval);
    }
  }

  final Pacing pacing = new Pacing();
  private final boolean adaptive;
  private long started, submitted;
  private final Port port;
  private final int limit;
  private final byte[] image;
  private byte[] message;
  volatile int uploadedBytes;
  private int stage, offset, pos, index, seq, percent = -1;
  private boolean fast, last, local, replied, ended;
  private final ByteArrayOutputStream response = new ByteArrayOutputStream();

  Transfer(Port p, int limit, boolean fast, byte[] image) {
    this(p, limit, fast, image, false);
  }

  Transfer(Port p, int limit, boolean fast, byte[] image, boolean adaptive) {
    this.adaptive = adaptive && fast && limit >= 244;
    this.port = p;
    this.limit = limit;
    this.fast = fast;
    this.image = image;
  }

  void start(byte[] id, boolean clock, Calendar time) {
    begin(Wire.start(id, clock, time));
  }

  private void begin(byte[] bytes) {
    if (stage != 2 && bytes.length >= limit) {
      end("packet_size");
      return;
    }
    message = bytes;
    pos = index = seq = 0;
    replied = false;
    response.reset();
    if (stage == 2) {
      percent = Math.max(percent, 0);
      if (adaptive) started = port.nanos();
    }
    port.progress(PHASES[stage], percent);
    next();
  }

  private boolean reliable(int fragment, int remaining) {
    return !fast || stage != 2 || fragment == 0 || remaining <= limit - 1
        || (fragment + 1) % pacing.interval == 0;
  }

  private byte[] fragment() {
    int n = Math.min(limit - 1, message.length - pos);
    byte[] packet = new byte[n + 1];
    System.arraycopy(message, pos, packet, 1, n);
    pos += n;
    last = pos == message.length;
    packet[0] = (byte) ((index & 7) | (last ? 0 : 32));
    index++;
    return packet;
  }

  private void next() {
    if (ended) return;
    boolean ack = reliable(index, message.length - pos);
    local = false;
    port.deadline(stage >= 2 ? 30 : 10);
    if (adaptive && stage == 2) submitted = port.nanos();
    if (!ack && adaptive && port.batches()) {
      int count = 1;
      while (count < 4 && !reliable(index + count, message.length - pos - count * (limit - 1)))
        count++;
      if (count > 1) {
        byte[][] packets = new byte[count][];
        for (int i = 0; i < count; i++) packets[i] = fragment();
        if (!port.writeGroup(packets)) end("write");
        return;
      }
    }
    byte[] packet = fragment();
    if (!port.write(packet, ack)) {
      if (ack) {
        end("write");
        return;
      }
      fast = false;
      if (!port.write(packet, true)) end("write");
    }
  }

  void completed(boolean success) {
    if (ended) return;
    if (local || !success) {
      end("write");
      return;
    }
    if (adaptive && fast && stage == 2 && port.nanos() - submitted >= 250_000_000L)
      pacing.slow();
    local = true;
    advance();
  }

  void receive(byte[] b) {
    if (ended) return;
    if (!last
        || replied
        || b == null
        || b.length < 2
        || (b[0] & 199) != (seq++ & 7)
        || response.size() + b.length - 1 > 8192) {
      end("unexpected");
      return;
    }
    response.write(b, 1, b.length - 1);
    if ((b[0] & 32) == 0) {
      String result;
      try {
        result = Wire.reply(response.toByteArray(), stage == 0);
      } catch (IllegalArgumentException e) {
        end("malformed");
        return;
      }
      if (result != null) {
        end(result);
        return;
      }
      replied = true;
      advance();
    }
  }

  private void advance() {
    if (!local || last && !replied) return;
    if (stage == 2) {
      int sent = Math.min(offset + 60000, image.length) - (message.length - pos);
      uploadedBytes = Math.max(0, sent);
      int pct = Math.min(99, Math.max(0, sent) * 100 / image.length);
      if (pct != percent) port.progress("upload", percent = pct);
    }
    if (!last) {
      next();
      return;
    }
    if (adaptive && fast && stage == 2) pacing.confirmed(port.nanos() - started, index);
    if (stage == 0) {
      stage = 1;
      begin(new byte[] {5, 7, 1, 2, 0, 2, 2, 1, 2});
    } else if (stage == 3) end("accepted");
    else {
      if (stage == 2) offset += 60000;
      if (offset < image.length) {
        stage = 2;
        begin(Wire.part(image, offset));
      } else {
        stage = 3;
        begin(new byte[] {5, 4, 1, 2, 0, 10});
      }
    }
  }

  void end(String result) {
    if (!ended) {
      ended = true;
      port.finish(result);
    }
  }
}
