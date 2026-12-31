// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection;

import java.io.*;
import java.util.*;

final class Transfer {
  interface Port {
    boolean write(byte[] packet, boolean acknowledged);

    void deadline(int seconds);

    void progress(String phase, int percent);

    void finish(String result);
  }

  private static final String[] PHASES = {"start", "open", "upload", "commit"};
  private final Port port;
  private final int limit;
  private final byte[] image;
  private byte[] message;
  private int stage, offset, pos, index, seq, percent = -1;
  private boolean fast, last, local, replied, ended;
  private final ByteArrayOutputStream response = new ByteArrayOutputStream();

  Transfer(Port p, int limit, boolean fast, byte[] image) {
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
    if (stage == 2) percent = Math.max(percent, 0);
    port.progress(PHASES[stage], percent);
    next();
  }

  private void next() {
    if (ended) return;
    int n = Math.min(limit - 1, message.length - pos);
    byte[] packet = new byte[n + 1];
    System.arraycopy(message, pos, packet, 1, n);
    pos += n;
    last = pos == message.length;
    packet[0] = (byte) ((index & 7) | (last ? 0 : 32));
    boolean ack = !fast || stage != 2 || index == 0 || last || index % 8 == 7;
    index++;
    local = false;
    port.deadline(stage >= 2 ? 30 : 10);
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
      int pct = Math.min(99, Math.max(0, sent) * 100 / image.length);
      if (pct != percent) port.progress("upload", percent = pct);
    }
    if (!last) {
      next();
      return;
    }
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
