// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.app.*;
import android.content.*;
import android.os.*;
import java.util.concurrent.*;
import org.openreflection.Remote;

/** User-started LAN listener. Only the unlocked activity may arm NFC. */
public final class RemoteListener extends Service {
    private static final String STATUS = "remote_status", ALERT = "remote_request";
    private static final int ACTIVE = 1601, REQUEST = 1602;
    private static volatile boolean foreground;
    private static RemoteListener instance;
    private final ScheduledExecutorService worker = Executors.newSingleThreadScheduledExecutor();
    private final Handler main = new Handler(Looper.getMainLooper());
    private String announced;
    private int misses;
    private final ProbeDelay delay=new ProbeDelay();
    static boolean connected(Context context){
        try{
            var manager=context.getSystemService(android.net.ConnectivityManager.class);
            var caps=manager.getNetworkCapabilities(manager.getActiveNetwork());
            return caps!=null && (caps.hasTransport(android.net.NetworkCapabilities.TRANSPORT_WIFI)
                ||caps.hasTransport(android.net.NetworkCapabilities.TRANSPORT_ETHERNET)
                ||caps.hasTransport(android.net.NetworkCapabilities.TRANSPORT_VPN));
        }catch(RuntimeException unavailable){return false;}
    }

    static void visible(boolean resumed) {
        foreground = resumed;
        if (resumed && instance != null) instance.clearAlert();
    }

    static void restore(Context context) {
        if (instance == null && enabled(context) && !enable(context)) disable(context);
    }

    static boolean enabled(Context context) {
        return context.getSharedPreferences("phoneTap", 0).getBoolean("listen", false);
    }

    static boolean enable(Context context) {
        SharedPreferences prefs = context.getSharedPreferences("phoneTap", 0);
        NotificationManager manager = context.getSystemService(NotificationManager.class);
        if (!prefs.contains("key") || !manager.areNotificationsEnabled()) return false;
        manager.createNotificationChannel(new NotificationChannel(STATUS, "NFC remote listener",
            NotificationManager.IMPORTANCE_LOW));
        manager.createNotificationChannel(new NotificationChannel(ALERT, "Skipper tap requests",
            NotificationManager.IMPORTANCE_HIGH));
        if (manager.getNotificationChannel(ALERT).getImportance() == NotificationManager.IMPORTANCE_NONE)
            return false;
        prefs.edit().putBoolean("listen", true).apply();
        try {
            context.startForegroundService(new Intent(context, RemoteListener.class));
            return true;
        } catch (RuntimeException restricted) {
            prefs.edit().remove("listen").apply();
            return false;
        }
    }

    static void disable(Context context) {
        context.getSharedPreferences("phoneTap", 0).edit().remove("listen").apply();
        context.stopService(new Intent(context, RemoteListener.class));
    }

    private Notification.Builder notification(String channel, String title, String text) {
        Intent launch = getPackageManager().getLaunchIntentForPackage(getPackageName());
        return new Notification.Builder(this, channel)
            .setSmallIcon(android.R.drawable.stat_notify_sync)
            .setContentTitle(title).setContentText(text)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(PendingIntent.getActivity(this, 0, launch,
                PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT));
    }

    @Override public void onCreate() {
        super.onCreate();
        instance = this;
        PendingIntent stop = PendingIntent.getService(this, 1,
            new Intent(this, RemoteListener.class).setAction("stop"), PendingIntent.FLAG_IMMUTABLE);
        startForeground(ACTIVE, notification(STATUS, "Windows NFC remote", "Listening for paired PC requests")
            .setOngoing(true).addAction(new Notification.Action.Builder(null, "Stop", stop).build()).build());
        worker.scheduleWithFixedDelay(this::poll, 0, 5, TimeUnit.SECONDS);
    }

    @Override public int onStartCommand(Intent intent, int flags, int startId) {
        if (!enabled(this) || (intent != null && "stop".equals(intent.getAction()))) {
            disable(this);
            return START_NOT_STICKY;
        }
        return START_STICKY;
    }

    private void poll() {
        if (foreground || !enabled(this)){delay.reset();return;}
        if(!connected(this)){delay.reset();return;}
        if(!delay.due(android.os.SystemClock.elapsedRealtime()))return;
        SharedPreferences prefs = getSharedPreferences("phoneTap", 0);
        String key = prefs.getString("key", "");
        String address = prefs.getString("address", "");
        String request = Remote.pendingTap("openreflection:tap:1:" + address + ":" + key);
        delay.complete(android.os.SystemClock.elapsedRealtime(),request!=null);
        main.post(() -> {
            if (instance != this || foreground || !enabled(this)
                || !key.equals(prefs.getString("key", "")) || !address.equals(prefs.getString("address", ""))) return;
            if (request == null) {
                if (++misses >= 2 && announced != null) clearAlert();
                return;
            }
            misses = 0;
            if (request.equals(announced) || request.equals(prefs.getString("openedRequest", ""))) return;
            announced = request;
            getSystemService(NotificationManager.class).notify(REQUEST,
                notification(ALERT, "Tap Skipper", "Unlock and open the NFC remote to continue.")
                    .setAutoCancel(true).setTimeoutAfter(90000).build());
        });
    }

    private void clearAlert() {
        getSystemService(NotificationManager.class).cancel(REQUEST);
        announced = null;
    }

    @Override public void onDestroy() {
        instance = null;
        worker.shutdownNow();
        clearAlert();
        super.onDestroy();
    }

    @Override public IBinder onBind(Intent intent) { return null; }
}
