// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.app.Activity;
import android.media.AudioAttributes;
import android.os.Build;
import android.os.VibrationAttributes;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.os.VibratorManager;
import java.util.Map;
import org.openreflection.FrameSender;

/** One foreground NFC owner for both local sends and Windows selections. */
final class FrameTransfer implements FrameSender.Host {
    interface Observer {
        void update(String text, int percent);
        void finished(boolean success, String report);
    }

    private final Activity host;
    private final Observer observer;
    private FrameSender sender;
    private PhoneTap remote;
    private byte[] prepared;
    private boolean waitForScreen;
    private String report = "";

    FrameTransfer(Activity host, Observer observer) {
        this.host = host;
        this.observer = observer;
    }

    // Activities construct this adapter before Android attaches their context.
    void resume() {
        if (sender == null) sender = new FrameSender(host, this);
        sender.onResume();
    }
    void pause() { if (sender != null) sender.onPause(); }
    void dispose() { if (sender != null) sender.dispose(); }
    void permission(int code, String[] names, int[] results) {
        if (sender != null) sender.onRequestPermissionsResult(code, names, results);
    }
    boolean busy() { return sender != null && Boolean.TRUE.equals(sender.progress().get("busy")); }
    boolean tapArmed() { return busy() && Boolean.TRUE.equals(sender.progress().get("nfcArmed")); }
    String report() { return report; }
    void cancel() { if (sender != null && remote == null) sender.stop(); }
    void armTap() { if (sender != null && remote == null) sender.armNfc(); }
    void start(byte[] raw) { start(raw, false); }
    void start(byte[] raw, boolean wait) {
        if (busy()) return;
        waitForScreen = wait;
        prepared = raw;
        try {
            if (sender != null) {
                sender.setFast(host.getSharedPreferences("Main", 0).getBoolean("fast", false));
                sender.setAdaptive(host.getSharedPreferences("Main", 0).getBoolean("adaptiveBle", false));
                if (sender.send(false)) return;
            }
            observer.update("Transfer paused", -1);
            observer.finished(false, "Transfer paused");
        } finally {
            prepared = null;
        }
    }

    void handoff(PhoneTap owner, String qr) {
        if (sender == null || busy()) throw new IllegalStateException();
        sender.setFast(host.getSharedPreferences("Main", 0).getBoolean("fast", false));
        sender.setAdaptive(host.getSharedPreferences("Main", 0).getBoolean("adaptiveBle", false));
        remote = owner;
        if (!sender.handoff(qr, null)) {
            remote = null;
            throw new IllegalStateException();
        }
        if (remote == owner) sender.armNfc();
    }
    void stopRemote(PhoneTap owner) {
        if (remote == owner) sender.stop();
    }

    @Override public void nfcTapAccepted() {
        // This is intentional transfer confirmation, separate from editing
        // haptics and presentation motion. Read the preference at each tap.
        try {
            VibratorManager manager = host.getSystemService(VibratorManager.class);
            if (manager == null) return;
            Vibrator vibrator = manager.getDefaultVibrator();
            if (!vibrator.hasVibrator()) return;
            Object selected = host.getSharedPreferences("Main", 0).getAll().get(NfcTapFeedback.KEY);
            NfcTapFeedback.Pulse pulse = NfcTapFeedback.pulse(selected, vibrator.hasAmplitudeControl());
            if (pulse == null) return;
            VibrationEffect effect = VibrationEffect.createOneShot(pulse.duration(), pulse.amplitude());
            if (Build.VERSION.SDK_INT >= 33) {
                vibrator.vibrate(effect, new VibrationAttributes.Builder()
                    .setUsage(VibrationAttributes.USAGE_TOUCH).build());
            } else {
                vibrator.vibrate(effect, new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build());
            }
        } catch (RuntimeException unavailable) {
            // The transfer still proceeds on phones without usable haptics.
        }
    }

    @Override public byte[] raster(boolean alternate) { return prepared; }
    @Override public void disableFast() {
        host.getSharedPreferences("Main", 0).edit().putBoolean("fast", false).apply();
    }
    @Override public void changed(Map<String,Object> state) {
        String phase = (String) state.get("phase");
        boolean running = Boolean.TRUE.equals(state.get("busy"));
        if (remote != null) {
            PhoneTap owner = remote;
            if (!running) remote = null;
            owner.changed(phase, running, (Integer) state.get("percent"),state);
            return;
        }
        report = phase;
        observer.update((String) state.get("text"), (Integer) state.get("percent"));
        if (!running) observer.finished(Boolean.TRUE.equals(state.get("accepted")), report);
        else if ("prompt".equals(phase) && !waitForScreen) sender.armNfc();
    }

    // These strings are also the Flutter phase identifiers.
    @Override public String text(String phase) {
        return switch (phase) {
            case "idle" -> "";
            case "prepare" -> "Preparing…";
            case "permission" -> "Allow nearby devices";
            case "permission_denied" -> "Allow nearby devices to send photos";
            case "nfc" -> "Enable NFC and retry";
            case "bluetooth" -> "Enable Bluetooth and retry";
            case "prompt", "tap" -> "Tap the NFC corner of your frame";
            case "retry" -> "Lift the phone and tap again";
            case "lift", "scan" -> "Move your phone away from the NFC corner";
            case "connect" -> "Connecting to frame";
            case "discover" -> "Checking frame services";
            case "mtu" -> "Negotiating packet size";
            case "subscribe" -> "Enabling frame replies";
            case "start", "open" -> "Checking frame access";
            case "upload" -> "Sending photo";
            case "commit" -> "Waiting for the frame";
            case "accepted" -> "Your frame is refreshing.";
            case "cancelled" -> "Transfer stopped";
            case "timeout" -> "Transfer timed out. Move closer and retry.";
            case "lost", "connect_failed" -> "Connection lost. Move closer and retry.";
            case "denied", "refused" -> "Couldn’t get permission to send to this frame.";
            case "incompatible", "packet_size" -> "Incompatible frame channel";
            case "frame_busy" -> "Frame busy. Try again.";
            case "raster" -> "Refresh the preview first";
            default -> "Couldn’t send this photo. Try again.";
        };
    }
}
