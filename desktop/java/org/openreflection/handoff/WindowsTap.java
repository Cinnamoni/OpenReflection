// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.net.*;
import java.nio.file.*;
import java.time.LocalDateTime;
import java.util.*;
import java.util.concurrent.*;

final class WindowsTap {
    private volatile String status = "Ready";
    private ServerSocket listener;
    private Process helper;
    private long generation;
    private static Path keyPath() {
        return Path.of(System.getenv("LOCALAPPDATA"), "OpenReflection", "phone.key");
    }
    static String addresses() throws IOException {
        List<String> ips = new ArrayList<>();
        for (NetworkInterface net : Collections.list(NetworkInterface.getNetworkInterfaces()))
            if (net.isUp()) for (InetAddress ip : Collections.list(net.getInetAddresses()))
                if (ip instanceof Inet4Address && ip.isSiteLocalAddress()) ips.add(ip.getHostAddress());
        return String.join(", ", ips);
    }
    synchronized String pair() throws IOException {
        stop();
        Files.createDirectories(keyPath().getParent());
        String key = TapLink.newKey();
        Files.writeString(keyPath(), key);
        return key;
    }
    static boolean paired() { return Files.isRegularFile(keyPath()); }
    synchronized void forget() throws IOException { stop(); Files.deleteIfExists(keyPath()); }
    String status() { return status; }
    synchronized void stop() {
        generation++;
        if (listener != null) try { listener.close(); } catch (IOException ignored) {}
        if (helper != null) helper.destroyForcibly();
        helper = null;
        listener = null;
        status = "Stopped";
    }
    private synchronized void update(long ticket, String message) throws IOException {
        if (ticket != generation) throw new IOException();
        status = message;
    }
    synchronized void start(byte[] raster, String ip) throws Exception {
        stop();
        long ticket = generation;
        String key = Files.readString(keyPath());
        if (!Arrays.asList(addresses().split(", ")).contains(ip) || ip.isEmpty()) throw new IOException();
        ServerSocket server = listener = new ServerSocket(TapLink.PORT, 4, InetAddress.getByName(ip));
        status = "Waiting for phone tap (90 seconds)";
        Thread thread = new Thread(() -> {
            try (server) {
                byte[] id = null;
                long deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(90);
                while (id == null && System.nanoTime() < deadline && !server.isClosed()) {
                    server.setSoTimeout(1000);
                    try (Socket phone = server.accept()) {
                        if (!phone.getInetAddress().isSiteLocalAddress()) continue;
                        phone.setSoTimeout(2500);
                        id = TapLink.receive(phone, key);
                    } catch (SocketTimeoutException ignored) {
                    } catch (Exception rejected) {
                        update(ticket, "Tap rejected. Check pairing and retry.");
                    }
                }
                server.close();
                if (id == null) { update(ticket, "Tap timed out. Try again."); return; }
                update(ticket, "Looking for the tapped frame…");
                upload(ticket, id, new Photo().encode(raster));
                update(ticket, "Frame accepted the photo. Check the display.");
            } catch (Exception error) {
                try { update(ticket, "Transfer stopped. Check Bluetooth, frame access and range."); }
                catch (IOException cancelled) {}
            }
        }, "WindowsTap");
        thread.setDaemon(true);
        thread.start();
    }

    // The helper owns the WinRT objects. Only the shared Java session can issue commands.
    private void upload(long ticket, byte[] id, byte[] image) throws Exception {
        Process radio;
        synchronized (this) {
            if (generation != ticket) return;
            helper = radio = new ProcessBuilder(Path.of("openreflection_ble.exe").toAbsolutePath().toString()).start();
        }
        try (var out = new DataOutputStream(radio.getOutputStream());
             var in = new DataInputStream(radio.getInputStream())) {
            out.write(id);
            out.flush();
            int limit = in.readUnsignedShort();
            boolean extended = in.readBoolean();
            try (var session = new UploadSession(image, id, extended ? LocalDateTime.now() : null, limit, false)) {
                while (session.stage() != UploadSession.Stage.ACCEPTED) {
                    int percent = session.percent();
                    update(ticket, percent < 0 ? "Checking frame access…" : "Sending photo · " + percent + "%");
                    if (session.ready()) {
                        byte[] packet = session.send();
                        out.writeShort(packet.length);
                        out.write(packet);
                        out.flush();
                    }
                    int size = in.readUnsignedShort();
                    if (size == 0) session.written();
                    else {
                        if (size > 512) throw new IOException();
                        byte[] reply = new byte[size];
                        in.readFully(reply);
                        session.receive(reply);
                    }
                }
                out.writeShort(0);
                out.flush();
                if (!radio.waitFor(5, TimeUnit.SECONDS) || radio.exitValue() != 0) throw new IOException();
            }
        } finally {
            radio.destroyForcibly();
            synchronized (this) { if (helper == radio) helper = null; }
        }
    }
}
