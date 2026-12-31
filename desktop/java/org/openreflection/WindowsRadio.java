// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection;

import java.io.*;
import java.util.Calendar;
import java.util.concurrent.*;

/** Desktop adapter for the independent Android codec and command state machine. */
public final class WindowsRadio {
    private WindowsRadio() {}

    @FunctionalInterface
    public interface Progress {
        void changed(int percent, long writtenBytes, long elapsedMs) throws IOException;
    }

    /** A process-level watchdog bounds blocked OS calls and pipe writes. */
    private static final class Watchdog implements AutoCloseable {
        private final Process radio;
        private final ScheduledThreadPoolExecutor clock = new ScheduledThreadPoolExecutor(1, r -> {
            Thread t = new Thread(r, "WindowsBleDeadline");
            t.setDaemon(true);
            return t;
        });
        private ScheduledFuture<?> timeout;
        private long generation;
        Watchdog(Process radio) {
            this.radio = radio;
            clock.setRemoveOnCancelPolicy(true);
        }
        synchronized void arm(int seconds) {
            long ticket = ++generation;
            if (timeout != null) timeout.cancel(false);
            timeout = clock.schedule(() -> {
                synchronized (this) {
                    if (ticket == generation) radio.destroyForcibly();
                }
            }, seconds, TimeUnit.SECONDS);
        }
        public synchronized void close() {
            generation++;
            if (timeout != null) timeout.cancel(false);
            clock.shutdownNow();
        }
    }

    public static final class Prepared {
        private final byte[] image;
        private final long millis;
        private Prepared(byte[] raster) {
            long start = System.nanoTime();
            Wire.validate(raster);
            image = Wire.encode(raster);
            millis = TimeUnit.NANOSECONDS.toMillis(System.nanoTime() - start);
        }
    }

    public static Prepared prepare(byte[] raster) { return new Prepared(raster); }

    public static String send(Process radio, byte[] id, Prepared prepared, boolean fast, boolean adaptive, Progress progress) throws IOException {
        try (Watchdog watchdog = new Watchdog(radio)) {
            DataOutputStream out = new DataOutputStream(radio.getOutputStream());
            DataInputStream in = new DataInputStream(radio.getInputStream());
            byte[] image = prepared.image;
            String stats = exchange(in, out, id, image, fast, watchdog::arm, progress, adaptive);
            // The protocol has latched acceptance. Release the connection
            // promptly, with a bounded forced-close fallback.
            watchdog.arm(5);
            try {
                out.writeShort(0);
                out.flush();
                if (!radio.waitFor(5, TimeUnit.SECONDS)) radio.destroyForcibly();
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                radio.destroyForcibly();
            } catch (IOException e) {
                radio.destroyForcibly();
            }
            return stats + " · prepare " + prepared.millis + " ms";
        } finally {
            radio.destroyForcibly();
        }
    }

    @FunctionalInterface
    interface Deadline { void arm(int seconds); }

    static String exchange(DataInputStream in, DataOutputStream out, byte[] id, byte[] image,
                           boolean fast, Deadline deadline, Progress progress) throws IOException {
        return exchange(in, out, id, image, fast, deadline, progress, false);
    }

    static String exchange(DataInputStream in, DataOutputStream out, byte[] id, byte[] image,
                           boolean fast, Deadline deadline, Progress progress, boolean adaptive) throws IOException {
        if (id.length != 6 || image.length == 0) throw new IOException("Invalid transfer input");
        long discovery = System.nanoTime();
        deadline.arm(60);
        out.write(id);
        out.flush();
        int header = in.readUnsignedShort();
        boolean grouped = adaptive && fast && (header & 0xc000) == 0xc000;
        int limit = header & (grouped ? 0x3fff : 0x7fff);
        boolean quick = fast && (header & 0x8000) != 0;
        if (limit < 20 || limit > 512) throw new IOException("Invalid radio packet limit");
        int clock = in.readUnsignedByte();
        if (clock > 1) throw new IOException("Invalid radio clock flag");
        final long started = System.nanoTime();
        class Driver implements Transfer.Port {
            IOException error;
            String result;
            int pendingBytes, pendingWrites, groups;
            long written;
            int acknowledged, unchecked;
            boolean pendingReliable;
            int percent = -1;

            public void deadline(int seconds) { deadline.arm(seconds); }
            public void progress(String phase, int value) { percent = value; }
            public boolean batches() { return grouped; }
            public boolean writeGroup(byte[][] packets) {
                if (pendingWrites != 0 || error != null || !grouped) {
                    error = new IOException("Invalid group state");
                    return false;
                }
                try {
                    // One pipe request, one completion, sequential WinRT operations.
                    int length = 2;
                    for (byte[] packet : packets) length += 2 + packet.length;
                    java.nio.ByteBuffer request = java.nio.ByteBuffer.allocate(length);
                    request.putShort((short) (0xc000 | packets.length));
                    for (byte[] packet : packets) {
                        request.putShort((short) packet.length).put(packet);
                        pendingBytes += packet.length;
                    }
                    pendingWrites = packets.length;
                    pendingReliable = false;
                    groups++;
                    out.write(request.array());
                    out.flush();
                    return true;
                } catch (IOException e) {
                    error = e;
                    return false;
                }
            }
            public boolean write(byte[] packet, boolean reliable) {
                if (pendingWrites != 0 || error != null) {
                    error = new IOException("Invalid radio write state");
                    return false;
                }
                pendingBytes = packet.length;
                pendingWrites = 1;
                pendingReliable = reliable;
                try {
                    out.writeShort(packet.length | (reliable ? 0 : 0x8000));
                    out.write(packet);
                    out.flush();
                    return true;
                } catch (IOException e) {
                    // Uncertain pipe delivery is not proof of synchronous refusal.
                    // Do not let the protocol attempt a second write.
                    error = e;
                    return false;
                }
            }
            public void finish(String value) { result = value; }
            long elapsed() { return TimeUnit.NANOSECONDS.toMillis(System.nanoTime() - started); }
        }
        Driver driver = new Driver();
        Transfer transfer = new Transfer(driver, limit, quick, image, grouped);
        transfer.start(id, clock == 1, Calendar.getInstance());
        int reported = -2;
        while (driver.result == null) {
            if (reported != driver.percent) {
                reported = driver.percent;
                progress.changed(reported, driver.written, driver.elapsed());
            }
            int size = in.readUnsignedShort();
            if (size == 0) {
                if (driver.pendingWrites == 0) throw new IOException("Unexpected write completion");
                driver.written += driver.pendingBytes;
                if (driver.pendingReliable) driver.acknowledged++; else driver.unchecked += driver.pendingWrites;
                driver.pendingWrites = driver.pendingBytes = 0;
                transfer.completed(true);
            } else {
                if (size < 2 || size > 512) throw new IOException("Radio link lost or malformed event");
                byte[] reply = new byte[size];
                in.readFully(reply);
                transfer.receive(reply);
            }
        }
        if (driver.error != null) throw driver.error;
        if (!"accepted".equals(driver.result)) throw new IOException("Frame transfer: " + driver.result);
        long elapsed = driver.elapsed();
        return String.format(java.util.Locale.ROOT, "%.1f KiB/s · %d encoded bytes · %d ms · %d reliable writes · %d fast writes",
            image.length * 1000.0 / Math.max(1, elapsed) / 1024, image.length, elapsed,
            driver.acknowledged, driver.unchecked)
            + (grouped ? " · groups " + driver.groups + " · peak interval " + transfer.pacing.peak
                + " · backoffs " + transfer.pacing.backoffs : "")
            + " · packet limit " + limit + " B · setup "
            + TimeUnit.NANOSECONDS.toMillis(started - discovery) + " ms";
    }
}
