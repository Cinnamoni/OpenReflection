// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.net.*;
import java.nio.file.*;
import java.time.LocalDateTime;
import java.util.*;
import java.util.concurrent.*;
import java.util.function.Predicate;

final class WindowsTap {
    private volatile String status = "Ready";
    private ServerSocket listener;
    private Socket acceptedPhone;
    private Process helper;
    private long generation;
    private boolean closed;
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
        // Closing a listening socket does not close an already accepted
        // connection. Interrupt authentication too, before it can acknowledge.
        if (acceptedPhone != null) try { acceptedPhone.close(); } catch (IOException ignored) {}
        acceptedPhone = null;
        if (helper != null) helper.destroyForcibly();
        helper = null;
        listener = null;
        status = "Stopped";
    }
    synchronized void shutdown() {
        closed = true;
        stop();
    }
    private synchronized boolean register(long ticket, Socket phone) {
        if (ticket != generation || closed) return false;
        acceptedPhone = phone;
        return true;
    }
    private synchronized void release(Socket phone) {
        if (acceptedPhone == phone) acceptedPhone = null;
    }
    private synchronized void update(long ticket, String message) throws IOException {
        if (ticket != generation) throw new IOException();
        status = message;
    }
    synchronized void start(byte[] raster, String ip) throws Exception {
        if (closed) throw new IOException("Phone tap is closed");
        stop();
        String key = Files.readString(keyPath());
        if (!Arrays.asList(addresses().split(", ")).contains(ip) || ip.isEmpty()) throw new IOException();
        startListener(raster, new ServerSocket(TapLink.PORT, 4, InetAddress.getByName(ip)),
            key, InetAddress::isSiteLocalAddress);
    }
    private synchronized void startListener(byte[] raster, ServerSocket server, String key,
                                            Predicate<InetAddress> allowedPeer) {
        long ticket = generation;
        listener = server;
        status = "Waiting for phone tap (90 seconds)";
        Thread thread = new Thread(() -> {
            try (server) {
                byte[] id = null;
                long deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(90);
                while (id == null && System.nanoTime() < deadline && !server.isClosed()) {
                    server.setSoTimeout(1000);
                    try (Socket phone = server.accept()) {
                        if (!allowedPeer.test(phone.getInetAddress())) continue;
                        if (!register(ticket, phone)) return;
                        try {
                            phone.setSoTimeout(2500);
                            id = TapLink.receive(phone, key);
                        } finally { release(phone); }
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

    // Exercise the real listener with a synthetic loopback peer. No saved
    // pairing, private LAN access or Bluetooth hardware is needed.
    static void selfTest() throws Exception {
        var tap = new WindowsTap();
        var loopback = InetAddress.getLoopbackAddress();
        try {
            for (boolean shutdown : new boolean[]{false, true}) {
                try (var server = new ServerSocket(0, 1, loopback);
                     var phone = new Socket()) {
                    tap.startListener(new byte[0], server, TapLink.newKey(), InetAddress::isLoopbackAddress);
                    phone.connect(new InetSocketAddress(loopback, server.getLocalPort()));
                    phone.setSoTimeout(3000);
                    // The challenge proves the peer is accepted and blocked
                    // inside authentication, not only queued at accept().
                    TapLink.read(phone, 32);
                    if (shutdown) tap.shutdown(); else tap.stop();
                    phone.setSoTimeout(1000); // shorter than the 2.5-second auth timeout
                    try {
                        if (phone.getInputStream().read() != -1)
                            throw new AssertionError("Cancelled peer received data");
                    } catch (SocketTimeoutException e) {
                        throw new AssertionError("Cancelled phone socket remained open", e);
                    } catch (SocketException expected) {
                        // TCP reset also means the peer was closed promptly.
                    }
                    if (!server.isClosed() || !"Stopped".equals(tap.status()))
                        throw new AssertionError("Phone-tap cancellation did not settle");
                }
            }
            try {
                tap.start(new byte[0], "");
                throw new AssertionError("Closed transfer session restarted");
            } catch (IOException expected) {
                if (!"Phone tap is closed".equals(expected.getMessage())) throw expected;
            }
        } finally { tap.shutdown(); }
        System.out.println("Windows phone tap: accepted socket cancellation, retry and host shutdown passed");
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
