// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.app.Activity;
import android.bluetooth.*;
import android.bluetooth.le.*;
import android.os.*;
import java.time.LocalDateTime;
import java.util.*;
import static android.Manifest.permission.*;

final class FrameTransfer {
    interface Observer {
        void update(String text, int percent);
        void finished(boolean success, String report);
    }
    private static final UUID SERVICE = UUID.fromString("ee8e0001-8a02-4918-919d-e974aebff0a9");
    private static final UUID DATA = UUID.fromString("ee8e0003-8a02-4918-919d-e974aebff0a9");
    private static final UUID CCCD = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb");
    private static final int REQUEST = 412;
    private final Activity host;
    private final Observer observer;
    private final Handler main = new Handler(Looper.getMainLooper());
    private final StringBuilder log = new StringBuilder();
    private Attempt current;
    private FrameReader reader;
    private boolean foreground;
    private void disarm() {
        if (reader != null) reader.disarm();
        reader = null;
        if (foreground) FrameReader.suppress(host);
        else FrameReader.restore(host);
    }

    FrameTransfer(Activity host, Observer observer) {
        this.host = host;
        this.observer = observer;
    }
    boolean busy() { return current != null; }
    String report() { return log.toString(); }
    void start(byte[] image) { start(image, false); }
    void start(byte[] image, boolean waitForTapScreen) {
        if (busy()) return;
        disarm();
        log.setLength(0);
        current = new Attempt(image, waitForTapScreen);
        current.guard(current::prepare);
    }
    boolean tapArmed() { return reader != null; }
    void armTap() {
        if (foreground && busy() && current.step == Step.TAP && reader == null)
            current.guard(current::arm);
    }
    void resume() {
        foreground = true;
        if (reader == null) FrameReader.suppress(host);
        if (busy() && !current.waitForTapScreen) armTap();
    }
    void permission(int request) {
        if (request != REQUEST || !busy() || current.step != Step.PERMISSION) return;
        if (current.allowed()) current.guard(current::read);
        else current.end(false, "Allow nearby devices to send photos");
    }
    void cancel() { if (busy()) current.end(false, "Transfer stopped"); }
    void pause() {
        foreground = false;
        if (busy() && current.step != Step.PERMISSION) current.end(false, "Transfer paused");
        disarm();
    }

    private enum Step { PERMISSION, TAP, SCAN, CONNECT, DISCOVER, MTU, SUBSCRIBE, UPLOAD }

    // Each attempt owns its callbacks. Stale messages cannot affect a later transfer.
    private final class Attempt extends BluetoothGattCallback {
        private final android.content.SharedPreferences prefs = host.getSharedPreferences("Main", 0);
        private final boolean fast = prefs.getBoolean("fast", true);
        private final Runnable timeout = () -> end(false, "Transfer timed out. Move closer and retry.");
        private Step step = Step.PERMISSION;
        private BluetoothLeScanner scanner;
        private BluetoothGatt link;
        private BluetoothGattCharacteristic channel;
        private byte[] image, id;
        private int limit = 20, progress = -1;
        private boolean extended, usedFast;
        private UploadSession session;
        private UploadSession.Stage stage;

        private final boolean waitForTapScreen;
        Attempt(byte[] image, boolean waitForTapScreen) {
            this.image = image;
            this.waitForTapScreen = waitForTapScreen;
        }
        void guard(Runnable action) {
            if (current != this) return;
            try { action.run(); }
            catch (SecurityException e) { end(false, "Check nearby devices permission"); }
            catch (RuntimeException e) { end(false, "Unable to continue during " + (stage == null ? step : stage)); }
        }
        void post(Runnable action) { main.post(() -> guard(action)); }
        void event(BluetoothGatt g, Step expected, Runnable action) {
            post(() -> { if (g == link && step == expected) action.run(); });
        }
        void deadline(int seconds) {
            main.removeCallbacks(timeout);
            main.postDelayed(timeout, seconds * 1000L);
        }
        void enter(Step next, String text, int seconds) {
            step = next;
            log.append(text).append('\n');
            observer.update(text, -1);
            deadline(seconds);
        }
        boolean allowed() {
            return host.checkSelfPermission(BLUETOOTH_SCAN) == 0 && host.checkSelfPermission(BLUETOOTH_CONNECT) == 0;
        }
        void prepare() {
            if (allowed()) { read(); return; }
            enter(Step.PERMISSION, "Allow nearby devices", 90);
            host.requestPermissions(new String[]{BLUETOOTH_SCAN, BLUETOOTH_CONNECT}, REQUEST);
        }
        void read() {
            BluetoothManager manager = host.getSystemService(BluetoothManager.class);
            BluetoothAdapter adapter = manager == null ? null : manager.getAdapter();
            if (adapter == null || !adapter.isEnabled() || (scanner = adapter.getBluetoothLeScanner()) == null) {
                end(false, "Enable Bluetooth and retry");
                return;
            }
            enter(Step.TAP, "Tap the NFC corner of your frame", 45);
            if (!waitForTapScreen) armTap();
        }
        void arm() {
            deadline(45);
            reader = new FrameReader(host);
            try { reader.start(value -> post(() -> tapped(value))); }
            catch (IllegalStateException e) { end(false, "Enable NFC and retry"); }
        }
        void tapped(byte[] value) {
            if (step != Step.TAP) return;
            if (value == null) { observer.update("Lift the phone and tap again", -1); return; }
            id = value;
            try {
                host.getSystemService(VibratorManager.class).getDefaultVibrator()
                    .vibrate(VibrationEffect.createOneShot(65, VibrationEffect.DEFAULT_AMPLITUDE));
            } catch (RuntimeException ignored) {}
            enter(Step.SCAN, "Move your phone away from the NFC corner", 15);
            disarm();
            scanner.startScan(Collections.emptyList(), new ScanSettings.Builder()
                .setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build(), scan);
        }
        private final ScanCallback scan = new ScanCallback() {
            @Override public void onScanFailed(int code) {
                post(() -> { if (step == Step.SCAN) end(false, "Scan failed (" + code + ")"); });
            }
            @Override public void onScanResult(int type, ScanResult result) {
                post(() -> match(result));
            }
        };
        void stopScan() {
            if (scanner != null && id != null) {
                try { scanner.stopScan(scan); } catch (RuntimeException ignored) {}
            }
            scanner = null;
        }
        void match(ScanResult result) {
            if (step != Step.SCAN || !result.isConnectable() || result.getScanRecord() == null) return;
            android.util.SparseArray<byte[]> data = result.getScanRecord().getManufacturerSpecificData();
            if (data == null) return;
            for (int i = 0; i < data.size(); i++) {
                byte[] record = data.valueAt(i);
                if (!Identity.matches(id, record)) continue;
                extended = record.length > 6;
                stopScan();
                enter(Step.CONNECT, "Connecting to frame", 15);
                link = result.getDevice().connectGatt(host, false, this, BluetoothDevice.TRANSPORT_LE);
                if (link == null) end(false, "Connection unavailable");
                return;
            }
        }
        @Override public void onConnectionStateChange(BluetoothGatt g, int status, int state) {
            post(() -> {
                if (g != link) return;
                if (status != 0 || state == BluetoothProfile.STATE_DISCONNECTED) {
                    end(false, "Connection lost. Move closer and retry.");
                } else if (state == BluetoothProfile.STATE_CONNECTED && step == Step.CONNECT) {
                    enter(Step.DISCOVER, "Checking frame services", 15);
                    if (fast) g.requestConnectionPriority(BluetoothGatt.CONNECTION_PRIORITY_HIGH);
                    if (!g.discoverServices()) end(false, "Discovery unavailable");
                }
            });
        }
        @Override public void onServicesDiscovered(BluetoothGatt g, int status) {
            event(g, Step.DISCOVER, () -> {
                BluetoothGattService service = status == 0 ? g.getService(SERVICE) : null;
                channel = service == null ? null : service.getCharacteristic(DATA);
                int required = BluetoothGattCharacteristic.PROPERTY_NOTIFY | BluetoothGattCharacteristic.PROPERTY_WRITE;
                if (channel == null || (channel.getProperties() & required) != required) {
                    end(false, "Incompatible frame channel");
                    return;
                }
                enter(Step.MTU, "Negotiating packet size", 10);
                if (!g.requestMtu(517)) subscribe();
            });
        }
        @Override public void onMtuChanged(BluetoothGatt g, int mtu, int status) {
            event(g, Step.MTU, () -> {
                if (status == 0 && mtu >= 23) limit = Math.min(512, mtu - 3);
                subscribe();
            });
        }
        void subscribe() {
            enter(Step.SUBSCRIBE, "Enabling frame replies", 10);
            BluetoothGattDescriptor d = channel.getDescriptor(CCCD);
            if (d == null || !link.setCharacteristicNotification(channel, true)) {
                end(false, "Frame replies unavailable");
                return;
            }
            byte[] enable = BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE;
            boolean ok = Build.VERSION.SDK_INT >= 33 ? link.writeDescriptor(d, enable) == 0
                : d.setValue(enable) && link.writeDescriptor(d);
            if (!ok) end(false, "Subscription failed");
        }
        @Override public void onDescriptorWrite(BluetoothGatt g, BluetoothGattDescriptor d, int status) {
            event(g, Step.SUBSCRIBE, () -> {
                if (d.getCharacteristic() != channel || !CCCD.equals(d.getUuid())) return;
                if (status != 0) { end(false, "Frame rejected subscription"); return; }
                enter(Step.UPLOAD, "Checking frame access", 10);
                boolean quick = fast && (channel.getProperties() & BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE) != 0;
                session = new UploadSession(image, id, extended ? LocalDateTime.now() : null, limit, quick);
                pump();
            });
        }
        boolean queue(byte[] bytes, boolean quick) {
            int type = quick ? BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE : BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT;
            if (Build.VERSION.SDK_INT >= 33) return link.writeCharacteristic(channel, bytes, type) == 0;
            channel.setWriteType(type);
            return channel.setValue(bytes) && link.writeCharacteristic(channel);
        }
        void pump() {
            if (session.stage() == UploadSession.Stage.ACCEPTED) { end(true, "Your frame is refreshing."); return; }
            if (stage != session.stage() || progress != session.percent()) {
                if (stage != session.stage()) log.append(session.stage()).append('\n');
                stage = session.stage();
                progress = session.percent();
                observer.update(stage == UploadSession.Stage.COMMIT ? "Waiting for the frame" :
                    progress < 0 ? "Checking frame access" : "Sending photo", progress);
            }
            if (!session.ready()) return;
            boolean quick = session.quick();
            byte[] packet = session.send();
            if (!queue(packet, quick)) {
                if (!quick || !queue(packet, false)) { end(false, "Bluetooth write unavailable"); return; }
                session.slow();
            } else if (quick) usedFast = true;
            deadline(progress < 0 ? 10 : 30);
        }
        @Override public void onCharacteristicWrite(BluetoothGatt g, BluetoothGattCharacteristic c, int status) {
            event(g, Step.UPLOAD, () -> {
                if (c != channel) return;
                if (status != 0) { end(false, "Bluetooth write failed"); return; }
                session.written();
                pump();
            });
        }
        @Override public void onCharacteristicChanged(BluetoothGatt g, BluetoothGattCharacteristic c) {
            onCharacteristicChanged(g, c, c.getValue());
        }
        @Override public void onCharacteristicChanged(BluetoothGatt g, BluetoothGattCharacteristic c, byte[] value) {
            byte[] packet = value == null ? null : value.clone();
            event(g, Step.UPLOAD, () -> {
                if (c != channel) return;
                try { session.receive(packet); }
                finally { if (packet != null) Arrays.fill(packet, (byte) 0); }
                pump();
            });
        }
        void end(boolean success, String text) {
            if (current != this) return;
            current = null;
            main.removeCallbacks(timeout);
            stopScan();
            if (session != null) session.close();
            if (id != null) Arrays.fill(id, (byte) 0);
            image = null;
            if (link != null) {
                try { link.disconnect(); } catch (RuntimeException ignored) {}
                try { link.close(); } catch (RuntimeException ignored) {}
                link = null;
            }
            disarm();
            if (!success && usedFast && !text.equals("Transfer paused") && !text.equals("Transfer stopped"))
                prefs.edit().putBoolean("fast", false).apply();
            log.append(text);
            observer.update(text, success ? 100 : -1);
            observer.finished(success, report());
        }
    }
}
