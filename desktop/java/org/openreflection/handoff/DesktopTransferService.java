// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.*;
import io.flutter.plugin.common.MethodCall;
import java.io.*;
import java.util.*;
import java.util.concurrent.*;
import org.json.*;

/** Phone tap, accepted artwork history and Library synchronization lifecycle. */
final class DesktopTransferService {
    private final File home;
    private final ExecutorService worker;
    private final java.util.function.Supplier<SharedPreferences> settings;
    DesktopTransferService(File home,ExecutorService worker,java.util.function.Supplier<SharedPreferences> settings){
        this.home=home;this.worker=worker;this.settings=settings;
    }
    private SharedPreferences prefs(){return settings.get();}
    void start(){syncClock.scheduleWithFixedDelay(()->worker.execute(this::listenForSync),0,10,TimeUnit.SECONDS);}
    void close(){syncClock.shutdownNow();if(librarySync!=null)librarySync.stop();windowsTap.shutdown();}
    private final WindowsTap windowsTap = new WindowsTap();
    private final ScheduledExecutorService syncClock=Executors.newSingleThreadScheduledExecutor();
    boolean automaticSyncEnabled(){return prefs().getBoolean("autoLibrarySync",false);}
    boolean automaticSync(boolean enable)throws Exception{
        if(enable&&!WindowsTap.paired())throw new IOException("Pair Android first");
        if(!prefs().edit().putBoolean("autoLibrarySync",enable).commit())throw new IOException("Cannot save sync setting");
        if(!enable)librarySync().stopAutomatic();
        else listenForSync();
        return true;
    }
    private void listenForSync(){
        if(!automaticSyncEnabled()||!WindowsTap.paired())return;
        try{
            List<String> addresses=Arrays.asList(WindowsTap.addresses().split(", "));
            String ip=prefs().getString("syncInterface","");
            if(ip.isEmpty()&&addresses.size()==1)ip=addresses.get(0);
            if(ip.isEmpty()||!addresses.contains(ip))return;
            librarySync().automatic(true,java.net.InetAddress.getByName(ip),WindowsTap.pairingCode(),null);
        }catch(Exception unavailable){/* Retry when the chosen interface returns. */}
    }
    private LibrarySyncSession librarySync;
    private LibrarySyncSession librarySync(){
        if(librarySync==null)librarySync=new LibrarySyncSession(worker,new LibrarySyncStore(home,prefs()));
        return librarySync;
    }
    WindowsTap.Accepted acceptedTap(String snapshot){
        // The radio listener is not the studio worker. Serialize the accepted
        // raster with export, Library sync and retention mutations, and wait
        // for the result so WindowsTap can report a history failure correctly.
        return raw -> worker.submit(()->{
            if(prefs().getBoolean("keep",true))
                new LibraryStore(home,prefs()).record(false,raw,new JSONObject(snapshot).put("frame","skipper"));
            return null;
        }).get();
    }
    Object action(MethodCall m,java.util.function.Supplier<byte[]> target,String editInfo)throws Exception{
        switch(m.method){
            case "librarySyncStatus":return librarySync().status();
            case "librarySyncAllowReimport":
                new LibrarySyncStore(home,prefs()).allowReimport((String)m.arguments);return true;
            case "librarySyncHistory":return new LibrarySyncStore(home,prefs()).history();
            case "librarySyncDismiss":librarySync().stopManual();return true;
            case "librarySyncStop":librarySync().stop();return true;
            case "librarySyncStart":{
                String ip=(String)m.arguments;
                if(!Arrays.asList(WindowsTap.addresses().split(", ")).contains(ip)||ip.isEmpty())
                    throw new IOException("Choose a private Wi-Fi address");
                prefs().edit().putString("syncInterface",ip).apply();
                librarySync().start(true,java.net.InetAddress.getByName(ip),WindowsTap.pairingCode());return true;
            }
            case "tapAddresses": return WindowsTap.addresses();
            case "tapPaired": return WindowsTap.paired();
            case "tapPair": automaticSync(false);librarySync().stop();return windowsTap.pair();
            case "tapShowCode": return WindowsTap.pairingCode();
            case "tapForget": automaticSync(false);librarySync().stop();windowsTap.forget(); return true;
            case "tapStartPhone":
            case "tapStartFast":
            case "tapStart": {
                prefs().edit().putString("syncInterface",(String)m.arguments).apply();
                windowsTap.start(target.get(), (String)m.arguments, "tapStartFast".equals(m.method),
                    prefs().getBoolean("adaptiveBle",false), acceptedTap(editInfo), "tapStartPhone".equals(m.method));
                return true;
            }
            case "tapStatus": return windowsTap.status();
            case "tapStop": windowsTap.stop(); return true;
            default:throw new IllegalArgumentException("Unknown transfer command");
        }
    }
}
