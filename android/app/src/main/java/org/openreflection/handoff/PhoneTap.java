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
    private java.util.Map<String,Object> snapshot=java.util.Map.of("phase","idle","message","Ready");
    java.util.Map<String,Object> snapshot(){return snapshot;}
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
        var update=prefs.edit();
        if(!code.equals(prefs.getString("key",""))||!address.equals(prefs.getString("address",""))){
            update.remove("syncFailure").remove("syncFailureAt").remove("syncRetries")
                .remove("syncRetryAt").remove("syncSuccess");
        }
        update.putString("key",code).putString("address",address).apply();
    }

    void changed(String phase, boolean running, int percent, java.util.Map<String,Object> state) {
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
            case "permission" -> "Allow Bluetooth access to send from this phone.";
            case "permission_denied", "bluetooth" -> "Transfer stopped. Enable Bluetooth and grant access on this phone.";
            case "commit" -> "Sending photo · 99%";
            case "upload" -> "Sending photo · " + percent + "%";
            case "accepted" -> "Frame accepted the photo. Check the display.";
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
            case "handoff_failed" -> "Transfer stopped. Check Wi-Fi and pairing. Check the frame before retrying.";
            default -> running ? "Connecting to Skipper. Keep this phone nearby."
                : "Transfer stopped. Check Bluetooth and the frame before retrying.";
        };
        var next=new java.util.HashMap<>(state);
        next.put("message",status);
        snapshot=next;
    }
}
