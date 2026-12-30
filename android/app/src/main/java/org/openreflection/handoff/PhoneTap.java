// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.view.WindowManager;
import android.content.SharedPreferences;
import java.net.*;

final class PhoneTap {
    private final FlutterHome host;
    private boolean awake;
    private final SharedPreferences prefs;
    private FrameReader reader;
    private volatile Socket active;
    private String status = "Ready";
    PhoneTap(FlutterHome host) {
        this.host = host;
        prefs = host.getSharedPreferences("phoneTap", 0);
    }
    String status() { return status; }
    boolean paired() { return prefs.contains("key"); }
    void forget() { stop(); prefs.edit().clear().apply(); }
    void stop() {
        if (awake) {
            host.getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
            awake = false;
        }
        if (reader != null) {
            reader.close();
            reader = null;
            FrameReader.suppress(host);
            status = "Stopped";
        }
        Socket socket = active;
        active = null;
        if (socket != null) try { socket.close(); } catch (Exception ignored) {}
    }
    void arm(String address, String code) {
        stop();
        if (!code.isEmpty()) {
            if (!code.matches("[A-Za-z0-9_-]{22}") || !address.matches("[0-9]{1,3}(\\.[0-9]{1,3}){3}"))
                throw new IllegalArgumentException();
            prefs.edit().putString("key", code).putString("address", address).apply();
        }
        String ip = prefs.getString("address", ""), key = prefs.getString("key", "");
        if (!paired()) throw new IllegalArgumentException();
        FrameReader attempt = reader = new FrameReader(host);
        status = "Tap Skipper now";
        attempt.start(id -> host.runOnUiThread(() -> {
            if (reader != attempt) return;
            if (id == null) {
                status = "Lift the phone and tap Skipper again";
                return;
            }
            try {
                host.getSystemService(android.os.VibratorManager.class).getDefaultVibrator()
                    .vibrate(android.os.VibrationEffect.createOneShot(65, android.os.VibrationEffect.DEFAULT_AMPLITUDE));
            } catch (RuntimeException ignored) {}
            int flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON;
            if ((host.getWindow().getAttributes().flags & flag) == 0) {
                host.getWindow().addFlags(flag);
                awake = true;
            }
            status = "Contacting Windows…";
            Socket socket = active = new Socket();
            new Thread(() -> {
                String outcome = "Could not send tap. Check Wi-Fi, pairing and Windows firewall.";
                try (socket) {
                    InetAddress dest = InetAddress.getByName(ip);
                    if (!dest.isSiteLocalAddress()) throw new IllegalArgumentException();
                    socket.connect(new InetSocketAddress(dest, TapLink.PORT), 3000);
                    socket.setSoTimeout(4000);
                    TapLink.send(socket, key, id);
                    outcome = "Tap sent. Check Windows for progress.";
                    byte[] challenge = TapLink.requestCopy(socket);
                    outcome = "Tap sent. No copy received. Check the transfer on Windows.";
                    host.runOnUiThread(() -> {
                        if (reader == attempt) status = "Windows is sending to Skipper. Keep this screen open to save the photo.";
                    });
                    socket.setSoTimeout(600000);
                    byte[] raw = TapLink.readAccepted(socket, key, challenge);
                    if (active != socket) return;
                    outcome = "Frame accepted the photo. Could not save the Android copy. Check free space.";
                    int saved = host.saveWindowsPhoto(raw);
                    outcome = "Frame accepted the photo. " + (saved == TapLink.BOTH ?
                        "Saved to Recent and Sent." : saved == TapLink.RECENT ?
                        "Saved to Recent. Sent history is off." : "Saved to Recent. Could not save to Sent.");
                    TapLink.receipt(socket, key, challenge, saved);
                } catch (Exception ignored) {}
                String result = outcome;
                host.runOnUiThread(() -> {
                    if (reader == attempt) { stop(); status = result; }
                });
            }, "PhoneTap").start();
        }));
    }
}
