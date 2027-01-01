// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.net.*;
import java.nio.file.*;
import org.openreflection.WindowsRadio;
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
    static String pairingCode() throws IOException { return Files.readString(keyPath()); }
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
    synchronized void start(byte[] raster, String ip, boolean fast) throws Exception {
        start(raster, ip, fast, false);
    }
    synchronized void start(byte[] raster, String ip, boolean fast, boolean adaptive) throws Exception {
        start(raster, ip, fast, adaptive, null);
    }
    interface Accepted { void record(byte[] raster) throws Exception; }
    synchronized void start(byte[] raster, String ip, boolean fast, boolean adaptive, Accepted accepted) throws Exception {
        start(raster, ip, fast, adaptive, accepted, false);
    }
    synchronized void start(byte[] raster, String ip, boolean fast, boolean adaptive, Accepted accepted, boolean relay) throws Exception {
        if (closed) throw new IOException("Phone tap is closed");
        stop();
        String key = Files.readString(keyPath());
        if (!Arrays.asList(addresses().split(", ")).contains(ip) || ip.isEmpty()) throw new IOException();
        startListener(raster.clone(), new ServerSocket(TapLink.PORT, 4, InetAddress.getByName(ip)),
            key, InetAddress::isSiteLocalAddress, fast, fast && adaptive, accepted, relay);
    }
    private synchronized void startListener(byte[] raster, ServerSocket server, String key,
                                            Predicate<InetAddress> allowedPeer, boolean fast, boolean adaptive) {
        startListener(raster, server, key, allowedPeer, fast, adaptive, null, false);
    }
    synchronized void startListener(byte[] raster, ServerSocket server, String key,
            Predicate<InetAddress> allowedPeer, boolean fast, boolean adaptive, Accepted accepted, boolean relay) {
        long ticket = generation;
        listener = server;
        status = "Waiting for phone tap (90 seconds)";
        // Android does its own encoding when it owns Bluetooth.
        FutureTask<WindowsRadio.Prepared> prepared = new FutureTask<>(() -> WindowsRadio.prepare(raster));
        Thread encoder = new Thread(prepared, "WindowsTapEncode");
        encoder.setDaemon(true);
        if (!relay) encoder.start();
        Thread thread = new Thread(() -> {
            try (server) {
                byte[] id = null;
                byte[] request = TapLink.random(16);
                long deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(90);
                while (id == null && System.nanoTime() < deadline && !server.isClosed()) {
                    server.setSoTimeout(1000);
                    try {
                        Socket phone = server.accept();
                        try {
                            if (!allowedPeer.test(phone.getInetAddress())) continue;
                            if (!register(ticket, phone)) return;
                            phone.setSoTimeout(2500);
                            byte[] selected = TapLink.receive(phone, key, request, relay);
                            if (relay && selected != null) {
                                server.close();
                                try {
                                    update(ticket, "Sending to phone over Wi-Fi…");
                                    TapLink.relay(phone, key, selected, raster, percent ->
                                        update(ticket, percent < 0 ? "Connecting from Android…"
                                            : "Sending photo · " + percent + "%"));
                                } catch (Exception failure) {
                                    update(ticket, "Transfer stopped. Check the frame, phone Bluetooth and Wi-Fi. Both apps need phone transfer support.");
                                    return;
                                }
                            }
                            id = selected;
                        } finally {
                            release(phone);
                            try { phone.close(); } catch (IOException ignored) {}
                        }
                    } catch (SocketTimeoutException ignored) {
                    } catch (Exception rejected) {
                        update(ticket, "Tap rejected. Check pairing and retry.");
                    }
                }
                server.close();
                if (id == null) { update(ticket, "Tap timed out. Try again."); return; }
                String stats = "Sent via Android Bluetooth";
                if (!relay) {
                    update(ticket, "Looking for the tapped frame…");
                    stats = upload(ticket, id, prepared.get(), fast, adaptive);
                }
                String detail = "Check the display.";
                if (accepted != null) {
                    try { accepted.record(raster); }
                    catch (Exception failed) { detail = "Could not save to Sent on Windows."; }
                }
                update(ticket, "Frame accepted the photo. " + detail + "\n" + stats);
            } catch (Exception error) {
                try { update(ticket, "Transfer stopped. Check Bluetooth, frame access and range."); }
                catch (IOException cancelled) {}
            } finally {
                prepared.cancel(true);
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
            // The phone must receive EOF without offering a copy challenge.
            // An empty raster prevents this test from reaching real BLE.
            try (var server = new ServerSocket(0, 1, loopback);
                 var phone = new Socket()) {
                String key = TapLink.newKey();
                tap.startListener(new byte[0], server, key, InetAddress::isLoopbackAddress, false, false);
                phone.connect(new InetSocketAddress(loopback, server.getLocalPort()));
                phone.setSoTimeout(3000);
                TapLink.send(phone, key, new byte[]{1,2,3,4,5,6});
                phone.setSoTimeout(1000);
                if (phone.getInputStream().read() != -1)
                    throw new AssertionError("Windows retained the phone for an image copy");
                tap.stop();
            }
            for (boolean shutdown : new boolean[]{false, true}) {
                try (var server = new ServerSocket(0, 1, loopback);
                     var phone = new Socket()) {
                    tap.startListener(new byte[0], server, TapLink.newKey(), InetAddress::isLoopbackAddress, false, false);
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
                tap.start(new byte[0], "", false);
                throw new AssertionError("Closed transfer session restarted");
            } catch (IOException expected) {
                if (!"Phone tap is closed".equals(expected.getMessage())) throw expected;
            }
        } finally { tap.shutdown(); }
        System.out.println("Windows phone tap: accepted socket cancellation, retry and host shutdown passed");
    }

    // A fresh native radio owns each attempt; shared Transfer owns all commands.
    private String upload(long ticket, byte[] id, WindowsRadio.Prepared prepared, boolean fast, boolean adaptive) throws Exception {
        Process radio;
        synchronized (this) {
            if (generation != ticket) throw new IOException();
            ProcessBuilder builder = new ProcessBuilder(Path.of("openreflection_ble.exe").toAbsolutePath().toString());
            if (adaptive) builder.command().add("--adaptive");
            helper = radio = builder
                .redirectError(ProcessBuilder.Redirect.DISCARD).start();
        }
        try {
            return WindowsRadio.send(radio, id, prepared, fast, adaptive, (percent, bytes, elapsedMs) -> {
                String metrics = bytes > 0 && elapsedMs > 0 ? "\n" + bytes + " " + elapsedMs : "";
                update(ticket, percent < 0 ? "Checking frame access…" : "Sending photo · " + percent + "%" + metrics);
            });
        } finally {
            radio.destroyForcibly();
            synchronized (this) { if (helper == radio) helper = null; }
        }
    }
}
