// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.app.job.*;
import android.content.*;
import android.net.*;
import android.os.*;
import java.util.concurrent.*;

/** One process-wide studio lane prevents a scheduled import racing an Activity save. */
public final class LibrarySyncJob extends JobService {
    static final ExecutorService studio=Executors.newSingleThreadExecutor();
    private static final int PERIODIC=43874, INITIAL=43875;
    private static LibrarySyncSession session;
    static synchronized LibrarySyncSession session(Context context){
        if(session==null)session=new LibrarySyncSession(studio,
            new LibrarySyncStore(context.getFilesDir(),CalibrationPreferences.read(context)));
        return session;
    }
    static boolean enabled(Context c){
        return c.getSharedPreferences("phoneTap",0).getBoolean("autoLibrarySync",false);
    }
    static synchronized boolean configure(Context c,boolean enable){
        SharedPreferences pair=c.getSharedPreferences("phoneTap",0);
        JobScheduler jobs=c.getSystemService(JobScheduler.class);
        if(enable&&!pair.contains("key"))throw new IllegalStateException("Pair with Windows first");
        if(!pair.edit().putBoolean("autoLibrarySync",enable).commit())throw new IllegalStateException("Cannot save sync setting");
        if(!enable){
            jobs.cancel(PERIODIC);jobs.cancel(INITIAL);
            if(session!=null)session.stopAutomatic();
            return true;
        }
        try{
            for(int id:new int[]{PERIODIC,INITIAL}){
                JobInfo.Builder job=new JobInfo.Builder(id,new ComponentName(c,LibrarySyncJob.class))
                    .setRequiredNetwork(new NetworkRequest.Builder().addTransportType(NetworkCapabilities.TRANSPORT_WIFI).build())
                    .setBackoffCriteria(60000,JobInfo.BACKOFF_POLICY_EXPONENTIAL)
                    .setPersisted(true);
                if(id==PERIODIC)job.setPeriodic(TimeUnit.MINUTES.toMillis(15));
                else job.setMinimumLatency(1000);
                if(jobs.schedule(job.build())!=JobScheduler.RESULT_SUCCESS)throw new IllegalStateException("Sync scheduling failed");
            }
            return true;
        }catch(RuntimeException error){configure(c,false);throw error;}
    }
    static java.util.Map<String,Object> status(Context c){
        var data=session(c).status();
        var pair=c.getSharedPreferences("phoneTap",0);
        long last=Math.max((Long)data.get("lastSuccess"),pair.getLong("syncSuccess",0));
        data.put("lastSuccess",last);
        if(enabled(c)&&"idle".equals(data.get("phase"))){
            String reason=pair.getString("syncFailure","");
            if(!reason.isEmpty()){data.put("reason",reason);data.put("phase","error");}
        }
        return data;
    }
    private void recordFailure(String reason){
        getSharedPreferences("phoneTap",0).edit().putString("syncFailure",reason).apply();
    }
    private final Handler main=new Handler(Looper.getMainLooper());
    private JobParameters active;
    private final Runnable poll=new Runnable(){
        public void run(){
            if(active==null)return;
            if(session(LibrarySyncJob.this).automaticRunning())main.postDelayed(this,1000);
            else{
                JobParameters done=active;active=null;
                var state=session(LibrarySyncJob.this).status();
                String reason=(String)state.get("reason");
                var prefs=getSharedPreferences("phoneTap",0);
                boolean retry=enabled(LibrarySyncJob.this)&&("timeout".equals(reason)||"connection".equals(reason));
                int attempts=retry?prefs.getInt("syncRetries",0)+1:0;
                prefs.edit().putString("syncFailure",reason)
                    .putLong("syncSuccess",Math.max(prefs.getLong("syncSuccess",0),(Long)state.get("lastSuccess")))
                    .putInt("syncRetries",attempts>2?0:attempts).apply();
                jobFinished(done,retry&&attempts<=2);
            }
        }
    };
    @Override public boolean onStartJob(JobParameters params){
        synchronized(LibrarySyncJob.class){
            if(active!=null||!enabled(this))return false;
            if(params.getNetwork()==null){recordFailure("connection");return false;}
            SharedPreferences pair=getSharedPreferences("phoneTap",0);
            String ip=pair.getString("address","");
            if(!ip.matches("[0-9]{1,3}(\\.[0-9]{1,3}){3}")){recordFailure("address");return false;}
            try{
                if(!session(this).automatic(false,java.net.InetAddress.getByName(ip),pair.getString("key",""),
                    params.getNetwork()::bindSocket))return false;
                active=params;main.postDelayed(poll,1000);return true;
            }catch(Exception unavailable){recordFailure("session");return false;}
        }
    }
    @Override public boolean onStopJob(JobParameters params){
        if(active!=null&&active.getJobId()==params.getJobId()){
            active=null;main.removeCallbacks(poll);session(this).stopAutomatic();
        }
        return false;
    }
}
