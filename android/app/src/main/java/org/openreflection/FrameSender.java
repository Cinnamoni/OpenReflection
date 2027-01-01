// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection;

import android.Manifest;
import android.annotation.SuppressLint;
import android.app.Activity;
import android.bluetooth.*;
import android.bluetooth.le.*;
import android.content.pm.PackageManager;
import android.nfc.*;
import android.nfc.tech.Ndef;
import android.os.*;
import android.util.SparseArray;
import java.io.*;
import java.net.Socket;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicBoolean;

@SuppressLint("MissingPermission")
public final class FrameSender {
  public interface Host {
    byte[] raster(boolean alternate);

    String text(String phase);

    void disableFast();

    void nfcTapAccepted();

    void changed(Map<String, Object> snapshot);
  }

  private static final UUID SERVICE = UUID.fromString("ee8e0001-8a02-4918-919d-e974aebff0a9"),
      CHAR = UUID.fromString("ee8e0003-8a02-4918-919d-e974aebff0a9"),
      CCCD = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb");
  private final Activity activity;
  private final Host host;
  private final Handler main = new Handler(Looper.getMainLooper());
  private final ExecutorService pool = Executors.newFixedThreadPool(2);
  private final NfcAdapter nfc;
  private volatile Attempt current;
  private boolean resumed, disposed;
  private volatile boolean fast;
  private int permissionCode = 4100;
  private Map<String, Object> state;

  public FrameSender(Activity activity, Host host) {
    this.activity = activity;
    this.host = host;
    nfc = NfcAdapter.getDefaultAdapter(activity);
    publish("idle", -1);
  }

  private void publish(String phase, int percent) {
    Map<String, Object> m = new HashMap<>();
    m.put("phase", phase);
    m.put("busy", current != null);
    m.put("accepted", phase.equals("accepted"));
    m.put("nfcArmed", current != null && current.armed);
    m.put("percent", percent);
    if (current != null && current.tx != null && phase.equals("upload")) {
      m.put("uploaded", current.tx.uploadedBytes);
      m.put("elapsed", SystemClock.elapsedRealtime() - current.transferStart);
    }
    m.put("log", phase);
    m.put("text", host.text(phase));
    state = Collections.unmodifiableMap(m);
    Map<String, Object> snapshot = state;
    // Publish on the calling main thread before polling or starting another attempt.
    if (!phase.equals("idle")) host.changed(snapshot);
  }

  public Map<String, Object> progress() {
    return state;
  }

  private boolean adaptive;

  public void setAdaptive(boolean enabled) {
    if (current == null) adaptive = enabled;
  }

  public void setFast(boolean enabled) {
    if (current == null) fast = enabled;
  }

  public void onResume() {
    if (disposed) return;
    resumed = true;
    if (!reader(current != null && current.armed ? current : null) && current != null)
      current.finish("nfc");
    if (current != null && current.granted)
      current.post(
          () -> {
            if (resumed && current.granted) current.prompt();
          });
  }

  public void onPause() {
    resumed = false;
    if (current != null && !current.permission) stop();
    if (nfc != null)
      try {
        nfc.disableReaderMode(activity);
      } catch (RuntimeException ignored) {
      }
  }

  public void dispose() {
    onPause();
    stop();
    disposed = true;
    pool.shutdownNow();
  }

  public void stop() {
    if (current != null) current.finish("cancelled");
  }

  public boolean send(boolean alternate) {
    return launch(alternate, null, null);
  }

  public boolean handoff(String qr, Remote.Save save) {
    return launch(false, Objects.requireNonNull(qr), save);
  }

  private boolean launch(boolean alternate, String qr, Remote.Save save) {
    if (current != null || disposed || !resumed) return false;
    Attempt a = current = new Attempt(qr, save);
    publish("prepare", -1);
    try {
      if (nfc == null || !nfc.isEnabled()) {
        a.finish("nfc");
        return true;
      }
      if (qr != null) {
        a.prompt();
        return true;
      }
      byte[] raw = host.raster(alternate).clone();
      a.work =
          pool.submit(
              () -> {
                try {
                  long start = SystemClock.elapsedRealtime();
                  Wire.validate(raw);
                  byte[] encoded = Wire.encode(raw);
                  a.post(
                      () -> {
                        a.image = encoded;
                        a.prepareMs = SystemClock.elapsedRealtime() - start;
                        a.permissions();
                      });
                } catch (RuntimeException ex) {
                  a.post(() -> a.finish("raster"));
                }
              });
    } catch (RuntimeException ex) {
      a.finish("prepare_failed");
    }
    return true;
  }

  public boolean armNfc() {
    Attempt a = current;
    if (a == null || !resumed || !a.phase.equals("prompt")) return false;
    a.armed = true;
    a.stage("tap", 45);
    if (!reader(a)) {
      a.finish("nfc");
      return false;
    }
    return true;
  }

  private boolean reader(Attempt a) {
    if (!resumed || nfc == null) return false;
    try {
      int flags =
          NfcAdapter.FLAG_READER_NFC_A
              | NfcAdapter.FLAG_READER_NFC_B
              | NfcAdapter.FLAG_READER_NO_PLATFORM_SOUNDS;
      if (a == null) flags |= NfcAdapter.FLAG_READER_SKIP_NDEF_CHECK
          | NfcAdapter.FLAG_READER_NFC_F | NfcAdapter.FLAG_READER_NFC_V
          | NfcAdapter.FLAG_READER_NFC_BARCODE;
      nfc.enableReaderMode(
          activity,
          tag -> {
            if (a != null) a.tag(tag);
          },
          flags,
          null);
      return true;
    } catch (RuntimeException e) {
      return false;
    }
  }

  public boolean onRequestPermissionsResult(int code, String[] names, int[] results) {
    Attempt a = current;
    if (a == null || !a.permission || code != a.code) return false;
    a.permission = false;
    if (results.length == 0 || !a.allowed()) {
      a.finish("permission_denied");
      return true;
    }
    if (resumed) a.prompt();
    else a.granted = true;
    return true;
  }

  private final class Attempt extends BluetoothGattCallback implements Transfer.Port {
    final String qr;
    final Remote.Save save;
    final AtomicBoolean reading = new AtomicBoolean();
    private long expires;
    private final Runnable timeout = this::checkTimeout;
    private synchronized void checkTimeout() {
      if (current != this) return;
      long remaining = expires - SystemClock.uptimeMillis();
      if (remaining <= 0) finish("timeout");
      else main.postDelayed(timeout, remaining);
    }
    private HandlerThread radioThread;
    private volatile Handler radio;
    private volatile String terminal;
    private volatile boolean relaying;
    private volatile int relayPercent = -1;
    private long prepareMs, scanStart, transferStart;
    private int reliableWrites, fastWrites, txPhy, rxPhy;
    private boolean priorityRequested;
    volatile boolean armed;
    volatile Ndef activeTag;
    final Socket socket = new Socket();
    Future<?> work;
    boolean permission, granted, extended;
    int code, limit = 20, pct = -1;
    String phase = "prepare";
    byte[] id, image;
    BluetoothAdapter adapter;
    BluetoothLeScanner scanner;
    BluetoothGatt gatt;
    BluetoothGattCharacteristic ch;
    BluetoothGattDescriptor descriptor;
    Transfer tx;

    Attempt(String qr, Remote.Save save) {
      this.qr = qr;
      this.save = save;
    }

    void post(Runnable r) {
      main.post(
          () -> {
            if (current == this)
              try {
                r.run();
              } catch (RuntimeException ex) {
                finish("platform");
              }
          });
    }

    void callback(BluetoothGatt g, Runnable r) {
      Handler worker = radio;
      if (worker == null) return;
      worker.post(() -> {
        synchronized (Attempt.this) {
          if (current != this || terminal != null || g != gatt) return;
          try {
            r.run();
          } catch (RuntimeException failure) {
            finish("platform");
          }
        }
      });
    }

    public synchronized void deadline(int seconds) {
      long next = SystemClock.uptimeMillis() + seconds * 1000L;
      // An existing earlier wake-up rechecks the latest deadline.
      if (expires == 0 || next < expires) {
        main.removeCallbacks(timeout);
        main.postAtTime(timeout, next);
      }
      expires = next;
    }

    public void progress(String s, int p) {
      if (relaying && p >= 0) relayPercent = Math.min(99, p);
      phase = s;
      pct = p;
      if (Looper.myLooper() == main.getLooper()) publish(s, p);
      else post(() -> publish(s, p));
    }

    void stage(String s, int seconds) {
      deadline(seconds);
      progress(s, -1);
    }

    String[] needed() {
      return Build.VERSION.SDK_INT >= 31
          ? new String[] {Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT}
          : new String[] {Manifest.permission.ACCESS_FINE_LOCATION};
    }

    boolean allowed() {
      for (String name : needed())
        if (activity.checkSelfPermission(name) != PackageManager.PERMISSION_GRANTED) return false;
      return true;
    }

    void permissions() {
      if (allowed()) {
        prompt();
        return;
      }
      permission = true;
      stage("permission", 90);
      code = ++permissionCode;
      activity.requestPermissions(needed(), code);
    }

    void prompt() {
      granted = false;
      if (qr == null || relaying) {
        BluetoothManager bm = activity.getSystemService(BluetoothManager.class);
        adapter = bm == null ? null : bm.getAdapter();
        if (adapter == null || !adapter.isEnabled()) {
          finish("bluetooth");
          return;
        }
      }
      if (relaying) scan();
      else stage("prompt", 45);
    }

    void tag(Tag tag) {
      if (!armed || !reading.compareAndSet(false, true)) return;
      byte[] selected = null;
      try {
        Ndef tech = Ndef.get(tag);
        if (tech != null) {
          activeTag = tech;
          if (!armed) return;
          NdefMessage msg = tech.getCachedNdefMessage();
          if (msg == null) {
            tech.connect();
            msg = tech.getNdefMessage();
          }
          if (msg != null) {
            NdefRecord[] records = msg.getRecords();
            byte[][] fields = new byte[records.length][];
            for (int i = 0; i < records.length; i++) fields[i] = records[i].getPayload();
            selected = Wire.select(fields);
          }
        }
      } catch (Exception ignored) {
      } finally {
        Ndef old = activeTag;
        activeTag = null;
        closeQuietly(old);
      }
      byte[] found = selected;
      post(
          () -> {
            if (!armed) return;
            if (found == null) {
              reading.set(false);
              progress("retry", -1);
              return;
            }
            armed = false;
            reader(null);
            id = found;
            // This is the one accepted NFC read, shared by local transfer
            // and Windows handoff. Never vibrate for an invalid or stale tag.
            host.nfcTapAccepted();
            progress("lift", -1);
            if (qr == null) scan();
            else remote();
          });
    }

    void remote() {
      stage("handoff", 632);
      work =
          pool.submit(
              () -> {
                String outcome = Remote.exchange(socket, qr, id, save,
                    () -> post(() -> progress("copy_wait", -1)), new Remote.Relay() {
                      public void start(byte[] raw) {
                        byte[] encoded = Wire.encode(raw);
                        post(() -> {
                          relaying = true;
                          image = encoded;
                          permissions();
                        });
                      }

                      public int status() throws InterruptedException {
                        if (terminal == null) Thread.sleep(300);
                        String result = terminal;
                        if (result == null) return relayPercent;
                        return "accepted".equals(result) ? 100 : -2;
                      }
                    });
                post(() -> finish(outcome));
              });
    }

    final ScanCallback listener =
        new ScanCallback() {
          public void onScanFailed(int code) {
            post(
                () -> {
                  if (scanner != null) finish("scan_failed");
                });
          }

          public void onScanResult(int type, ScanResult result) {
            post(() -> match(result));
          }

          public void onBatchScanResults(List<ScanResult> results) {
            for (ScanResult r : results) onScanResult(0, r);
          }
        };

    void scan() {
      scanStart = SystemClock.elapsedRealtime();
      stage("scan", 15);
      scanner = adapter.getBluetoothLeScanner();
      if (scanner == null) {
        finish("bluetooth");
        return;
      }
      scanner.startScan(
          null,
          new ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build(),
          listener);
    }

    void stopScan() {
      BluetoothLeScanner s = scanner;
      scanner = null;
      if (s != null)
        try {
          s.stopScan(listener);
        } catch (RuntimeException ignored) {
        }
    }

    void match(ScanResult result) {
      if (scanner == null || !result.isConnectable() || result.getScanRecord() == null) return;
      SparseArray<byte[]> values = result.getScanRecord().getManufacturerSpecificData();
      if (values == null) return;
      for (int i = 0; i < values.size(); i++) {
        byte[] v = values.valueAt(i);
        if (!Wire.matches(id, v)) continue;
        extended = v.length > 6;
        stopScan();
        stage("connect", 15);
        radioThread = new HandlerThread("FrameGatt");
        radioThread.start();
        radio = new Handler(radioThread.getLooper());
        synchronized (this) {
          gatt = result.getDevice().connectGatt(activity, false, this, BluetoothDevice.TRANSPORT_LE);
        }
        if (gatt == null) finish("connect_failed");
        return;
      }
    }

    @Override
    public void onConnectionStateChange(BluetoothGatt g, int status, int state) {
      callback(
          g,
          () -> {
            if (status != 0 || state == BluetoothProfile.STATE_DISCONNECTED) {
              finish("lost");
              return;
            }
            if (state == BluetoothProfile.STATE_CONNECTED && phase.equals("connect")) {
              stage("discover", 15);
              if (!g.discoverServices()) finish("discovery_failed");
            }
          });
    }

    @Override
    public void onServicesDiscovered(BluetoothGatt g, int status) {
      callback(
          g,
          () -> {
            if (status != 0 || !phase.equals("discover")) {
              finish("discovery_failed");
              return;
            }
            BluetoothGattService service = g.getService(SERVICE);
            ch = service == null ? null : service.getCharacteristic(CHAR);
            if (ch == null
                || (ch.getProperties() & 24) != 24
                || (descriptor = ch.getDescriptor(CCCD)) == null) {
              finish("incompatible");
              return;
            }
            try {
              priorityRequested = g.requestConnectionPriority(BluetoothGatt.CONNECTION_PRIORITY_HIGH);
            } catch (RuntimeException unavailable) { /* Optional link hint. */ }
            try {
              if (adapter.isLe2MPhySupported()) {
                int mask = BluetoothDevice.PHY_LE_2M_MASK;
                g.setPreferredPhy(mask, mask, BluetoothDevice.PHY_OPTION_NO_PREFERRED);
              }
              g.readPhy();
            } catch (RuntimeException unavailable) { /* Keep negotiated defaults. */ }
            stage("mtu", 10);
            if (!g.requestMtu(517)) subscribe();
          });
    }

    @Override
    public void onPhyRead(BluetoothGatt g, int tx, int rx, int status) {
      onPhyUpdate(g, tx, rx, status);
    }

    @Override
    public void onPhyUpdate(BluetoothGatt g, int tx, int rx, int status) {
      if (status == BluetoothGatt.GATT_SUCCESS) callback(g, () -> {
        txPhy = tx;
        rxPhy = rx;
      });
    }

    @Override
    public void onMtuChanged(BluetoothGatt g, int mtu, int status) {
      callback(
          g,
          () -> {
            if (!phase.equals("mtu")) return;
            if (status == 0 && mtu >= 23) limit = Math.min(512, mtu - 3);
            subscribe();
          });
    }

    void subscribe() {
      stage("subscribe", 10);
      if (!gatt.setCharacteristicNotification(ch, true)) {
        finish("subscription_failed");
        return;
      }
      byte[] value = {1, 0};
      boolean ok =
          Build.VERSION.SDK_INT >= 33
              ? gatt.writeDescriptor(descriptor, value) == 0
              : descriptor.setValue(value) && gatt.writeDescriptor(descriptor);
      if (!ok) finish("subscription_failed");
    }

    @Override
    public void onDescriptorWrite(BluetoothGatt g, BluetoothGattDescriptor d, int status) {
      callback(
          g,
          () -> {
            if (d != descriptor || status != 0 || !phase.equals("subscribe")) {
              finish("subscription_failed");
              return;
            }
            transferStart = SystemClock.elapsedRealtime();
            tx = new Transfer(this, limit, fast && (ch.getProperties() & 4) != 0, image, adaptive);
            tx.start(id, extended, new GregorianCalendar(Locale.ROOT));
          });
    }

    private volatile long submission;
    private boolean usedFast;

    public boolean write(byte[] packet, boolean ack) {
      submission++;
      int type =
          ack
              ? BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT
              : BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE;
      boolean ok;
      if (Build.VERSION.SDK_INT >= 33) ok = gatt.writeCharacteristic(ch, packet, type) == 0;
      else {
        ch.setWriteType(type);
        ok = ch.setValue(packet) && gatt.writeCharacteristic(ch);
      }
      if (!ack && !ok) fast = false;
      if (ok) {
        if (ack) reliableWrites++;
        else {
          usedFast = true;
          fastWrites++;
        }
      }
      return ok;
    }

    @Override
    public void onCharacteristicWrite(BluetoothGatt g, BluetoothGattCharacteristic c, int status) {
      long ticket = submission;
      callback(
          g,
          () -> {
            if (ticket != submission || c != ch || tx == null) finish("unexpected");
            else tx.completed(status == 0);
          });
    }

    @Override
    public void onCharacteristicChanged(BluetoothGatt g, BluetoothGattCharacteristic c) {
      notification(g, c, c.getValue());
    }

    @Override
    public void onCharacteristicChanged(
        BluetoothGatt g, BluetoothGattCharacteristic c, byte[] bytes) {
      notification(g, c, bytes);
    }

    void notification(BluetoothGatt g, BluetoothGattCharacteristic c, byte[] bytes) {
      long ticket = submission;
      byte[] data = bytes == null ? null : bytes.clone();
      callback(
          g,
          () -> {
            if (ticket != submission || c != ch || tx == null) finish("unexpected");
            else tx.receive(data);
          });
    }

    public synchronized void finish(String reason) {
      if (current != this) return;
      if (terminal == null) terminal = reason;
      if (Looper.myLooper() != main.getLooper()) {
        main.post(() -> finish(terminal));
        return;
      }
      reason = terminal;
      if (radioThread != null) radioThread.quit();
      radio = null;
      if (transferStart != 0 && tx != null) {
        long elapsed = SystemClock.elapsedRealtime() - transferStart;
        android.util.Log.i("FrameGatt", "result=" + reason + " prepareMs=" + prepareMs
            + " setupMs=" + (transferStart - scanStart) + " transferMs=" + elapsed
            + " packetLimit=" + limit + " priorityRequested=" + priorityRequested
            + " phyTx=" + txPhy + " phyRx=" + rxPhy + " reliable=" + reliableWrites
            + " peakInterval=" + tx.pacing.peak + " backoffs=" + tx.pacing.backoffs
            + " fast=" + fastWrites + " encodedBytes=" + image.length
            + ("accepted".equals(reason) ? " KiB/s=" + image.length * 1000L / Math.max(1, elapsed) / 1024 : ""));
      }
      current = null;
      armed = false;
      main.removeCallbacks(timeout);
      stopScan();
      reader(null);
      // The exchange worker owns the final receipt and closes its socket.
      if (!relaying || "cancelled".equals(reason)) {
        if (work != null) work.cancel(true);
        closeQuietly(socket);
      }
      Ndef tech = activeTag;
      if (tech != null) pool.execute(() -> closeQuietly(tech));
      if (gatt != null) {
        try {
          gatt.disconnect();
        } catch (RuntimeException ignored) {
        }
        try {
          gatt.close();
        } catch (RuntimeException ignored) {
        }
      }
      gatt = null;
      image = id = null;
      tx = null;
      ch = null;
      descriptor = null;
      boolean accepted = "accepted".equals(reason);
      if (usedFast && !accepted && !"cancelled".equals(reason)) {
        fast = false;
        host.disableFast();
      }
      publish(reason, accepted ? 100 : pct);
    }
  }

  private static void closeQuietly(Closeable c) {
    if (c != null)
      try {
        c.close();
      } catch (Exception ignored) {
      }
  }
}
