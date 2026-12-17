// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.time.LocalDateTime;
import java.util.Arrays;

/** Single image, at most one outstanding write. Close on any protocol error. */
final class UploadSession implements AutoCloseable {
    enum Stage { START, OPEN, DATA, COMMIT, ACCEPTED, CLOSED }
    private final int limit;
    private byte[] image, message;
    private Stage stage;
    private Init command;
    private Reply reply;
    private int index, part, progress = -1;
    private boolean fast, pending, last, answered;

    UploadSession(byte[] image, byte[] id, LocalDateTime clock, int limit, boolean fast) {
        if (image == null || image.length == 0 || limit < 20 || limit > 512)
            throw new IllegalArgumentException();
        this.image = image;
        this.limit = limit;
        this.fast = fast;
        begin(Stage.START);
        message = command.begin(id, clock);
    }

    private void begin(Stage next) {
        clear();
        stage = next;
        command = new Init();
        reply = new Reply(next != Stage.START);
        index = 0;
        last = answered = pending = false;
    }

    Stage stage() { return stage; }
    int percent() { return progress; }
    boolean ready() { return message != null && !pending && !last; }
    boolean quick() { return stage == Stage.DATA && Speed.quick(fast, index, message.length, limit); }
    void slow() { fast = false; }

    byte[] send() {
        if (!ready()) throw new IllegalStateException();
        boolean single = stage == Stage.START || stage == Stage.OPEN;
        if (single && message.length > limit) throw new IllegalStateException();
        byte[] packet = single ? message.clone() : Photo.fragment(message, index, limit);
        index++;
        last = single || index * (limit - 1) >= message.length;
        pending = true;
        return packet;
    }

    void written() {
        if (!pending) throw new IllegalStateException();
        pending = false;
        if (stage == Stage.DATA)
            progress = TransferProgress.percent(image.length, part, message.length, index, limit);
        advance();
    }

    void receive(byte[] packet) {
        if (!last || answered || packet == null || packet.length < 2) throw new IllegalStateException();
        String result = command.accept(packet[0], packet.length);
        if (result != null && !result.startsWith("Final")) throw new IllegalStateException();
        if (reply.add(packet) == null) return;
        if (!reply.success || (stage == Stage.START && !reply.eligible)) throw new IllegalStateException();
        answered = true;
        advance();
    }

    // Android may deliver the frame reply before the final write callback.
    private void advance() {
        if (pending || !answered) return;
        switch (stage) {
            case START:
                begin(Stage.OPEN);
                message = command.openRequest();
                return;
            case OPEN: progress = 0; break;
            case DATA: part++; break;
            case COMMIT:
                close();
                stage = Stage.ACCEPTED;
                progress = 100;
                return;
            default: throw new IllegalStateException();
        }
        begin(part == Photo.count(image) ? Stage.COMMIT : Stage.DATA);
        command.expectReply();
        message = Photo.message(image, part);
    }
    private void clear() {
        if (message != null) Arrays.fill(message, (byte) 0);
        if (reply != null) reply.clear();
    }
    @Override public void close() {
        clear();
        image = message = null;
        pending = last = false;
        stage = Stage.CLOSED;
    }
}
