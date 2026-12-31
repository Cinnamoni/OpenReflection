// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.SharedPreferences;
import android.view.WindowManager;
import org.openreflection.Remote;

final class PhoneTap {
    private final FlutterHome host;
    private final SharedPreferences prefs;
    private boolean awake;
    private String status = "Ready";

    PhoneTap(FlutterHome host) {
        this.host = host;
        // Library sync shares these pairing records with the remote.
        prefs = host.getSharedPreferences("phoneTap", 0);
    }
    String status() { return status; }
    boolean paired() { return prefs.contains("key"); }
    void forget() { RemoteListener.disable(host); stop(); prefs.edit().clear().apply(); }
    void stop() { host.transport.stopRemote(this); }

    void arm(String address, String code) {
        if (code.isEmpty()) {
            address = prefs.getString("address", "");
            code = prefs.getString("key", "");
        }
        String qr = "openreflection:tap:1:" + address + ":" + code;
        Remote.validatePairing(qr);
        host.transport.handoff(this, qr);
        prefs.edit().putString("key", code).putString("address", address).apply();
    }

    void changed(String phase, boolean running) {
        int flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON;
        if ("handoff".equals(phase) && (host.getWindow().getAttributes().flags & flag) == 0) {
            host.getWindow().addFlags(flag);
            awake = true;
        }
        if (!running && awake) {
            host.getWindow().clearFlags(flag);
            awake = false;
        }
        status = switch (phase) {
            case "prepare", "prompt", "tap" -> "Tap Skipper now";
            case "retry" -> "Lift the phone and tap Skipper again";
            case "lift", "handoff" -> "Contacting Windows…";
            case "copy_wait" -> "Windows is sending to Skipper. Keep this screen open to save the photo.";
            case "selected" -> "Tap sent. Check Windows for progress.";
            case "copy_unknown" -> "Tap sent. No copy received. Check the transfer on Windows.";
            case "saved" -> "Frame accepted the photo. Saved to Recent and Sent.";
            case "recent" -> "Frame accepted the photo. Saved to Recent. Sent history is off.";
            case "sent_failed" -> "Frame accepted the photo. Saved to Recent. Could not save to Sent.";
            case "save_failed" -> "Frame accepted the photo. Could not save the Android copy. Check free space.";
            case "cancelled" -> "Stopped";
            case "timeout" -> "Tap timed out. Try again.";
            case "nfc" -> "Could not send tap. Enable NFC and retry.";
            default -> "Could not send tap. Check Wi-Fi, pairing and Windows firewall.";
        };
    }
}
