// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.app.Activity;
import android.content.*;
import android.content.pm.*;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import io.flutter.plugin.common.*;
import org.json.*;
import java.io.*;
import java.net.*;
import java.security.MessageDigest;
import java.util.*;
import java.util.concurrent.*;

/** Single app-scoped worker, completely independent of the rendering executors. */
final class ReleaseUpdater {
    private static final String API=UpdatePolicy.API+"releases/latest";
    private static ReleaseUpdater instance;
    static synchronized ReleaseUpdater get(Context context){
        if(instance==null)instance=new ReleaseUpdater(context.getApplicationContext());
        return instance;
    }
    private final Context app;
    private final SharedPreferences prefs;
    private final ReleaseCredentials credentials;
    private final ExecutorService worker=Executors.newSingleThreadExecutor();
    private final PackageInfo installed;
    private String phase="idle",error="";
    private JSONObject release;
    private long downloaded;
    private File ready;
    private ReleaseUpdater(Context app){
        this.app=app;
        prefs=app.getSharedPreferences("release_updates",Context.MODE_PRIVATE);
        credentials=new ReleaseCredentials(prefs);
        error=prefs.getString("lastCheckError","");
        if(UpdatePolicy.checkFailure(error))phase="error";
        try{installed=app.getPackageManager().getPackageInfo(app.getPackageName(),PackageManager.GET_SIGNING_CERTIFICATES);}
        catch(PackageManager.NameNotFoundException impossible){throw new IllegalStateException(impossible);}
        try{release=parse(new JSONObject(prefs.getString("release","{}")));}
        catch(Exception ignored){release=null;}
    }
    private synchronized Map<String,Object> status(){
        Map<String,Object> out=new HashMap<>();
        out.put("automatic",prefs.getBoolean("automatic",true));
        out.put("authenticated",credentials.exists());
        out.put("installed",installed.versionName);
        out.put("phase",phase);out.put("error",error);
        out.put("lastChecked",prefs.getLong("lastSuccess",0));
        out.put("downloaded",downloaded);
        out.put("supported",Arrays.asList(Build.SUPPORTED_ABIS).contains("arm64-v8a"));
        if(release!=null&&!UpdatePolicy.checkFailure(error)){
            out.put("version",release.optString("tag").substring(1));
            out.put("notes",release.optString("notes"));
            out.put("size",release.optLong("size"));
        }
        return out;
    }
    private boolean busy(){return phase.equals("checking")||phase.equals("downloading")||phase.equals("verifying");}
    void call(Activity activity,MethodCall call,MethodChannel.Result result){
        switch(call.method){
            case "status":result.success(status());break;
            case "automatic":
                prefs.edit().putBoolean("automatic",Boolean.TRUE.equals(call.arguments)).apply();
                result.success(status());break;
            case "credentials":setCredentials(call.arguments,result);break;
            case "check":check(activity,Boolean.TRUE.equals(call.arguments),result);break;
            case "download":download();result.success(status());break;
            case "install":install(activity,result);break;
            default:result.notImplemented();
        }
    }
    private synchronized void setCredentials(Object arg,MethodChannel.Result result){
        if(busy()){result.success(status());return;}
        try{
            if(arg==null)credentials.clear();
            else if(arg instanceof String)credentials.save(((String)arg).trim());
            else throw new IllegalArgumentException("Invalid credential");
            // Do not reuse a cached release after switching authorization.
            release=null;ready=null;downloaded=0;phase="idle";error="";
            prefs.edit().remove("release").remove("lastSuccess").remove("lastAttempt").remove("lastCheckError").apply();
        }catch(Exception e){failCheck("credentialsFailed");}
        result.success(status());
    }
    private synchronized void check(Activity activity,boolean manual,MethodChannel.Result result){
        long now=System.currentTimeMillis();
        if(busy()||!manual&&(!prefs.getBoolean("automatic",true)||!UpdatePolicy.due(now,prefs.getLong("lastAttempt",0)))){
            result.success(status());return;
        }
        prefs.edit().putLong("lastAttempt",now).apply();
        phase="checking";error="";
        worker.execute(()->{
            try{
                String access;
                try{access=credentials.read();}
                catch(Exception e){failCheck("credentialsFailed");return;}
                HttpURLConnection c=connection(URI.create(API));
                JSONObject raw;
                try{
                    c.setRequestProperty("Accept","application/vnd.github+json");
                    c.setRequestProperty("X-GitHub-Api-Version","2022-11-28");
                    if(access!=null)c.setRequestProperty("Authorization","Bearer "+access);
                    String problem=UpdatePolicy.checkError(c.getResponseCode());
                    if(!problem.isEmpty()){failCheck(problem);return;}
                    try(InputStream in=c.getInputStream()){
                        raw=new JSONObject(new String(readBounded(in,512*1024),java.nio.charset.StandardCharsets.UTF_8));
                    }
                }finally{c.disconnect();}
                JSONObject next=fromGithub(raw);
                if(access!=null&&next!=null&&next.optLong("assetId")<=0)throw new IOException("Missing release asset ID");
                synchronized(this){
                    if(!sameRelease(release,next))ready=null;
                    release=next;downloaded=ready==null?0:ready.length();
                    phase=ready==null?"idle":"ready";
                    prefs.edit().putString("release",next==null?"{}":next.toString())
                        .putLong("lastSuccess",System.currentTimeMillis()).remove("lastCheckError").apply();
                }
            }catch(Exception e){failCheck("checkFailed");}
            finally{activity.runOnUiThread(()->result.success(status()));}
        });
    }
    private JSONObject fromGithub(JSONObject raw)throws JSONException,IOException{
        if(!raw.has("tag_name"))throw new IOException("Missing release version");
        String tag=raw.optString("tag_name");
        if(raw.optBoolean("draft")||raw.optBoolean("prerelease"))throw new IOException("No stable release");
        if(UpdatePolicy.code(tag)<0)throw new IOException("Invalid release version");
        if(UpdatePolicy.code(tag)<=installed.getLongVersionCode())return null;
        JSONArray assets=raw.optJSONArray("assets");
        if(assets!=null)for(int i=0;i<assets.length();i++){
            JSONObject a=assets.optJSONObject(i);
            if(a==null||!UpdatePolicy.asset(tag).equals(a.optString("name")))continue;
            JSONObject p=new JSONObject();
            p.put("tag",tag);p.put("name",a.optString("name"));p.put("url",a.optString("browser_download_url"));
            p.put("assetId",a.optLong("id"));
            p.put("size",a.optLong("size",-1));p.put("digest",a.isNull("digest")?"":a.optString("digest"));
            String notes=raw.isNull("body")?"":raw.optString("body");
            p.put("notes",notes.substring(0,Math.min(24000,notes.length())));
            JSONObject checked=parse(p);
            if(checked!=null)return checked;
        }
        throw new IOException("No compatible release asset");
    }
    private JSONObject parse(JSONObject p){
        String tag=p.optString("tag");
        return UpdatePolicy.code(tag)>installed.getLongVersionCode()&&UpdatePolicy.validAsset(tag,p.optString("name"),
            p.optString("url"),p.optLong("size"),p.optString("digest"))?p:null;
    }
    private static boolean sameRelease(JSONObject a,JSONObject b){
        return a!=null&&b!=null&&a.toString().equals(b.toString());
    }
    private static byte[] readBounded(InputStream in,int max)throws IOException{
        ByteArrayOutputStream out=new ByteArrayOutputStream();
        byte[] bytes=new byte[8192];int n;
        long deadline=android.os.SystemClock.elapsedRealtime()+60000;
        while((n=in.read(bytes))!=-1){if(android.os.SystemClock.elapsedRealtime()>deadline||out.size()+n>max)throw new IOException("Response too large");out.write(bytes,0,n);}
        return out.toByteArray();
    }
    private static HttpURLConnection connection(URI uri)throws IOException{
        HttpURLConnection c=(HttpURLConnection)uri.toURL().openConnection();
        c.setInstanceFollowRedirects(false);c.setConnectTimeout(15000);c.setReadTimeout(20000);
        c.setUseCaches(false);c.setRequestProperty("Cache-Control","no-cache");
        c.setRequestProperty("User-Agent","OpenReflection-Updater");return c;
    }
    private synchronized void fail(String why){phase="error";error=why;}
    private synchronized void failCheck(String why){
        fail(why);prefs.edit().putString("lastCheckError",why).apply();
    }
    static File directory(Context c){return new File(c.getCacheDir(),"release-updates");}
    private synchronized void download(){
        if(busy()||release==null||UpdatePolicy.checkFailure(error)||!Arrays.asList(Build.SUPPORTED_ABIS).contains("arm64-v8a"))return;
        JSONObject next=release;phase="downloading";downloaded=0;error="";ready=null;
        worker.execute(()->{
            File dir=directory(app),tmp=new File(dir,next.optString("name")+".part"),apk=new File(dir,next.optString("name"));
            try{
                if(!dir.mkdirs()&&!dir.isDirectory())throw new IOException("Cache unavailable");
                if(apk.isFile()&&verify(apk,next)){
                    synchronized(this){ready=apk;downloaded=apk.length();phase="ready";}return;
                }
                // Delete only updater-owned stale files; never touch project storage.
                File[] old=dir.listFiles();
                if(old!=null)for(File f:old)if(!f.equals(apk)&&f.getName().matches("OpenReflection-[0-9]+\\.[0-9]{2}-arm64\\.apk(?:\\.part)?"))f.delete();
                // Bound redirects, file size and network time; never accept data from arbitrary hosts.
                String access;
                try{access=credentials.read();}
                catch(Exception e){failCheck("credentialsFailed");return;}
                URI authenticated=access==null?null:UpdatePolicy.assetApi(next.optLong("assetId"));
                URI uri=authenticated==null?URI.create(next.optString("url")):authenticated;
                boolean done=false;
                for(int hops=0;hops<6&&!done;hops++){
                    // The credential is sent only to the exact trusted GitHub asset API, never to a redirect.
                    boolean api=UpdatePolicy.authorizeAsset(uri,authenticated);
                    if(!api&&!UpdatePolicy.downloadHost(uri))throw new IOException("Untrusted redirect");
                    HttpURLConnection c=connection(uri);
                    try{
                        if(api){
                            c.setRequestProperty("Accept","application/octet-stream");
                            c.setRequestProperty("X-GitHub-Api-Version","2022-11-28");
                            c.setRequestProperty("Authorization","Bearer "+access);
                        }
                        int response=c.getResponseCode();
                        if(api&&(response==401||response==404)){failCheck(UpdatePolicy.checkError(response));return;}
                        if(response==301||response==302||response==303||response==307||response==308){
                            String location=c.getHeaderField("Location");
                            if(location==null)throw new IOException("Missing redirect");
                            uri=uri.resolve(location);continue;
                        }
                        if(response!=200)throw new IOException("HTTP "+response);
                        long expected=next.optLong("size"),total=0;
                        long length=c.getContentLengthLong();
                        if(length>=0&&length!=expected)throw new IOException("Unexpected download size");
                        try(InputStream in=c.getInputStream();FileOutputStream out=new FileOutputStream(tmp)){
                            byte[] buffer=new byte[65536];int n;
                            long deadline=android.os.SystemClock.elapsedRealtime()+300000;
                            while((n=in.read(buffer))!=-1){
                                total+=n;if(total>expected||android.os.SystemClock.elapsedRealtime()>deadline)throw new IOException("Download limit");
                                out.write(buffer,0,n);
                                synchronized(this){downloaded=total;}
                            }
                        }
                        if(total!=expected)throw new IOException("Incomplete download");
                        done=true;
                    }finally{c.disconnect();}
                }
                if(!done)throw new IOException("Too many redirects");
                // Keep the APK extension for Android's archive parser.
                if(!tmp.renameTo(apk))throw new IOException("Could not store download");
                synchronized(this){phase="verifying";}
                if(!verify(apk,next)){apk.delete();fail("verificationFailed");return;}
                synchronized(this){ready=apk;phase="ready";}
            }catch(Exception e){fail("downloadFailed");}
            finally{tmp.delete();}
        });
    }
    private boolean verify(File file,JSONObject expected){
        try{
            if(file.length()!=expected.optLong("size"))return false;
            String digest=expected.optString("digest");
            if(!digest.isEmpty()){
                MessageDigest hash=MessageDigest.getInstance("SHA-256");
                try(InputStream in=new FileInputStream(file)){
                    byte[] buf=new byte[65536];int n;while((n=in.read(buf))!=-1)hash.update(buf,0,n);
                }
                StringBuilder hex=new StringBuilder();
                for(byte b:hash.digest())hex.append(String.format(Locale.ROOT,"%02x",b&255));
                if(!digest.substring(7).equalsIgnoreCase(hex.toString()))return false;
            }
            PackageInfo archive=app.getPackageManager().getPackageArchiveInfo(file.getAbsolutePath(),PackageManager.GET_SIGNING_CERTIFICATES);
            if(archive==null||!app.getPackageName().equals(archive.packageName)
                ||!UpdatePolicy.newer(installed.getLongVersionCode(),archive.getLongVersionCode(),UpdatePolicy.code(expected.optString("tag")))
                ||archive.signingInfo==null||installed.signingInfo==null)return false;
            Signature[] a=archive.signingInfo.getApkContentsSigners(),b=installed.signingInfo.getApkContentsSigners();
            return a!=null&&b!=null&&a.length==1&&b.length==1&&a[0].equals(b[0]);
        }catch(Exception e){return false;}
    }
    private synchronized void install(Activity activity,MethodChannel.Result result){
        if(busy()||ready==null||release==null||UpdatePolicy.checkFailure(error)){result.success(status());return;}
        if(!app.getPackageManager().canRequestPackageInstalls()){
            try{activity.startActivity(new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,Uri.parse("package:"+app.getPackageName())));
                error="permissionRequired";}
            catch(ActivityNotFoundException e){error="installFailed";}
            result.success(status());return;
        }
        File apk=ready;JSONObject expected=release;phase="verifying";error="";
        worker.execute(()->{
            boolean verified=verify(apk,expected);
            activity.runOnUiThread(()->{
                synchronized(this){
                    if(!verified){ready=null;apk.delete();fail("verificationFailed");}
                    else{
                        phase="ready";
                        try{
                            if(activity.isFinishing()||activity.isDestroyed())throw new IllegalStateException();
                            Intent intent=new Intent(Intent.ACTION_VIEW);
                            intent.setDataAndType(UpdateApkProvider.uri(app,apk.getName()),"application/vnd.android.package-archive");
                            intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                            activity.startActivity(intent);
                        }catch(RuntimeException e){error="installFailed";}
                    }
                }
                result.success(status());
            });
        });
    }
}
