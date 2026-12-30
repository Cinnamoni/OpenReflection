// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.SharedPreferences;
import android.graphics.Bitmap;
import java.io.*;
import java.net.*;
import java.nio.file.*;
import java.util.*;
import java.util.concurrent.*;
import org.json.*;

/** Actual encrypted loopback between two independent, temporary workspaces. */
final class LibrarySyncCheck {
    private static final String PROJECT="1234567890123456";
    private static void check(boolean pass,String message){if(!pass)throw new AssertionError(message);}
    private static boolean busy(LibrarySyncSession session){
        String phase=(String)session.status().get("phase");
        return phase.equals("waiting")||phase.equals("connecting")||phase.equals("syncing");
    }
    private static void waitFor(LibrarySyncSession... sessions)throws Exception{
        long end=System.nanoTime()+TimeUnit.SECONDS.toNanos(45);
        while(System.nanoTime()<end){
            boolean done=true;
            for(LibrarySyncSession s:sessions){
                if(busy(s))done=false;
                else check(s.port()==-1,"Terminal phase still owns listener");
            }
            if(done)return;
            Thread.sleep(20);
        }
        throw new AssertionError("Sync timed out");
    }
    private static void sync(LibrarySyncSession pc,LibrarySyncSession phone,String key)throws Exception{
        pc.start(true,InetAddress.getLoopbackAddress(),key,0);
        phone.start(false,InetAddress.getLoopbackAddress(),key,pc.port());
        waitFor(pc,phone);
        check("success".equals(pc.status().get("phase"))&&"success".equals(phone.status().get("phase")),
            "Sync did not finish: "+pc.status()+" / "+phone.status());
    }
    private static void project(File root,String state)throws Exception{
        Bitmap image=Bitmap.createBitmap(12,16,Bitmap.Config.ARGB_8888);
        try{new Projects(root).save(PROJECT,image,state,null);}finally{image.recycle();}
    }
    static void run()throws Exception{
        Path area=Files.createTempDirectory("library-sync-check");
        ExecutorService pcWorker=Executors.newSingleThreadExecutor(),phoneWorker=Executors.newSingleThreadExecutor();
        LibrarySyncSession pc=null,phone=null;
        long start=System.nanoTime();
        try{
            File a=Files.createDirectory(area.resolve("pc")).toFile(),b=Files.createDirectory(area.resolve("phone")).toFile();
            SharedPreferences ap=new SharedPreferences(new File(a,"prefs")),bp=new SharedPreferences(new File(b,"prefs"));
            LibraryStore al=new LibraryStore(a,ap),bl=new LibraryStore(b,bp);
            LibrarySyncStore as=new LibrarySyncStore(a,ap),bs=new LibrarySyncStore(b,bp);
            pc=new LibrarySyncSession(pcWorker,as);phone=new LibrarySyncSession(phoneWorker,bs);
            project(a,"{\"edit\":{\"Brightness\":10}}");
            al.tags(new JSONObject().put(PROJECT,new JSONObject().put("name","Original")));
            byte[] raw=Studio.chart();
            String favourite=al.record(true,raw,new JSONObject().put("project",PROJECT));
            String sent=bl.record(false,raw,new JSONObject().put("frame","skipper"));
            String key=TapLink.newKey();
            InetAddress loop=InetAddress.getLoopbackAddress();
            check(pc.automatic(true,loop,key,null,0),"Automatic listener failed");
            check(!pc.automatic(true,loop,key,null,0),"Duplicate listener");
            pc.stopManual();
            check(pc.automaticRunning()&&pc.port()>0,"Dialog dismissal stopped automatic job");
            pc.stopAutomatic();waitFor(pc);
            check(!pc.automaticRunning()&&pc.port()==-1,"Disabled listener still bound");
            check(pc.automatic(true,loop,key,null,0),"Re-enable failed");
            java.util.concurrent.atomic.AtomicBoolean bound=new java.util.concurrent.atomic.AtomicBoolean();
            check(phone.automatic(false,loop,key,socket->bound.set(true),pc.port()),"Client failed");
            waitFor(pc,phone);
            check(bound.get()&&"success".equals(phone.status().get("phase"))&&"success".equals(pc.status().get("phase")),
                "Scheduled exchange failed");
            check(new Projects(b).read(PROJECT).contains("10"),"Missing synced project");
            check(bl.image(true,favourite).isFile()&&al.image(false,sent).isFile(),"Missing bidirectional photo");
            check(bl.tags().getJSONObject(PROJECT).getString("name").equals("Original"),"Lost project name");
            sync(pc,phone,key);
            check((int)pc.status().get("imported")==0&&(int)phone.status().get("imported")==0,"Repeat generated duplicate");
            project(a,"{\"edit\":{\"Brightness\":15}}");
            sync(pc,phone,key);
            check(new Projects(b).read(PROJECT).contains("15")&&new Projects(b).list(false).size()==1,
                "Uncontested edit did not update in place");
            // Two concurrent edits to the same project ID retain both originals.
            project(a,"{\"edit\":{\"Brightness\":20}}");
            project(b,"{\"edit\":{\"Brightness\":30}}");
            sync(pc,phone,key);
            check(new Projects(a).list(false).size()==2&&new Projects(b).list(false).size()==2,"Conflict copies missing");
            check(new Projects(a).read(PROJECT).contains("20")&&new Projects(b).read(PROJECT).contains("30"),"Original overwritten");
            check(as.history().contains("conflict")&&bs.history().contains("conflict"),"Missing conflict history");
            sync(pc,phone,key);
            check(new Projects(a).list(false).size()==2&&new Projects(b).list(false).size()==2,"Conflict echoed as duplicate");
            String token=bl.trash("favorite",favourite);
            sync(pc,phone,key);
            check(!bl.image(true,favourite).exists()&&al.image(true,favourite).exists(),"Local deletion propagated or resurrected");
            bl.restore(token,false);
            check(bl.image(true,favourite).exists(),"Explicit restore failed");
            String removed=al.trash("sent",sent);al.restore(removed,true);
            sync(pc,phone,key);
            check(!al.image(false,sent).exists()&&bl.image(false,sent).exists(),"Windows removal not local");
            as.allowReimport("sent/"+sent);
            sync(pc,phone,key);
            check(al.image(false,sent).isFile(),"Explicit reimport after permanent purge failed");
            // Recover a process interrupted after an active recipe was replaced.
            String before=new Projects(a).read(PROJECT);
            as.prepare("project/"+PROJECT,"project/"+PROJECT);
            project(a,"{\"edit\":{\"Brightness\":99}}");
            al.tags(new JSONObject().put(PROJECT,new JSONObject().put("name","Interrupted")));
            as.recover();
            check(before.equals(new Projects(a).read(PROJECT))&&
                !"Interrupted".equals(al.tags().getJSONObject(PROJECT).getString("name")),"Rollback lost active state");
            // Bad credentials cannot send any Library data.
            pc.start(true,InetAddress.getLoopbackAddress(),key,0);
            phone.start(false,InetAddress.getLoopbackAddress(),TapLink.newKey(),pc.port());
            waitFor(pc,phone);
            check("error".equals(pc.status().get("phase"))&&"error".equals(phone.status().get("phase")),"Wrong key accepted");
            // Delay the worker to prove cancellation stays busy until terminal
            // storage/log work finishes, rather than relying on a fixed sleep.
            pc.start(true,InetAddress.getLoopbackAddress(),key,0);
            CountDownLatch held=new CountDownLatch(1),release=new CountDownLatch(1);
            pcWorker.submit(()->{held.countDown();release.await();return null;});
            try{
                check(held.await(5,TimeUnit.SECONDS),"Could not hold storage worker");
                pc.stop();
                check(busy(pc),"Cancelled before storage/log cleanup");
                try{pc.start(true,InetAddress.getLoopbackAddress(),key,0);
                    throw new AssertionError("New session admitted during cleanup");
                }catch(IOException expected){check("Sync already running".equals(expected.getMessage()),"Unexpected restart error");}
            }finally{release.countDown();}
            waitFor(pc);
            check("cancelled".equals(pc.status().get("phase")),"Cancel failed");
            sync(pc,phone,key);
            check(as.history().contains("success")&&bs.history().contains("success"),"History missing");
            // Interrupt an authenticated upload after its first part header.
            String pending="1234567890999999";
            new Projects(b).copy(PROJECT,pending);
            pc.start(true,InetAddress.getLoopbackAddress(),key,0);
            try(Socket peer=new Socket(InetAddress.getLoopbackAddress(),pc.port());
                LibrarySyncStore.Snapshot snap=bs.snapshot("project/"+pending)){
                peer.setSoTimeout(5000);
                LibrarySyncLink link=new LibrarySyncLink(peer,key,false);
                JSONObject offer=LibrarySyncStore.describe(snap);
                link.send(offer.toString().getBytes(java.nio.charset.StandardCharsets.UTF_8));
                byte[] answer=link.read();
                check(answer.length==2&&answer[0]==1,"Receiver did not request pending record");
                // Deliberately close without any requested bytes.
            }
            waitFor(pc);
            check("error".equals(pc.status().get("phase"))&&!new Projects(a).file(pending,".json").exists(),
                "Interrupted item became visible");
            sync(pc,phone,key);
            check(new Projects(a).file(pending,".json").isFile(),"Interrupted item did not resume on retry");
            // Reject path traversal, mutated file and oversize offers before publication.
            try(LibrarySyncStore.Snapshot snap=as.snapshot("project/"+PROJECT)){
                JSONObject offer=LibrarySyncStore.describe(snap);
                LibrarySyncStore.verify(snap);
                Files.writeString(snap.file(2).toPath(),"{}");
                try{LibrarySyncStore.verify(snap);throw new AssertionError("Corruption accepted");}
                catch(IOException expected){}
                offer.put("lineage","project/../../evil");
                try{LibrarySyncStore.validateOffer(offer);throw new AssertionError("Invalid path accepted");}
                catch(IllegalArgumentException expected){}
            }
            System.out.println("Paired Library sync: bidirectional initial, repeat, edits/conflicts, local deletion, restore, wrong key, cancellation, retry and corruption passed in "+
                TimeUnit.NANOSECONDS.toMillis(System.nanoTime()-start)+" ms");
        }finally{
            if(pc!=null)pc.stop();if(phone!=null)phone.stop();
            pcWorker.shutdownNow();phoneWorker.shutdownNow();
            try(var files=Files.walk(area)){for(Path f:files.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(f);}
        }
    }
    private static void benchmark(int count)throws Exception{
        Path area=Files.createTempDirectory("library-sync-bench");
        ExecutorService aw=Executors.newSingleThreadExecutor(),bw=Executors.newSingleThreadExecutor();
        LibrarySyncSession a=null,b=null;
        try{
            File ar=Files.createDirectory(area.resolve("a")).toFile(),br=Files.createDirectory(area.resolve("b")).toFile();
            SharedPreferences ap=new SharedPreferences(new File(ar,"prefs")),bp=new SharedPreferences(new File(br,"prefs"));
            ap.edit().putInt("sentLimit",0).commit();bp.edit().putInt("sentLimit",0).commit();
            LibraryStore store=new LibraryStore(ar,ap),other=new LibraryStore(br,bp);
            byte[] raw=Studio.chart();int last=raw.length-1;
            for(int i=0;i<count;i++){
                raw[last]=(byte)(Photo.codes[i%6]*17);
                store.record(false,raw,new JSONObject());
            }
            a=new LibrarySyncSession(aw,new LibrarySyncStore(ar,ap));b=new LibrarySyncSession(bw,new LibrarySyncStore(br,bp));
            String key=TapLink.newKey();
            long start=System.nanoTime();sync(a,b,key);
            long initial=TimeUnit.NANOSECONDS.toMillis(System.nanoTime()-start);
            start=System.nanoTime();sync(a,b,key);
            long repeat=TimeUnit.NANOSECONDS.toMillis(System.nanoTime()-start);
            check(other.list(false).length==count,"Benchmark lost delivery identities");
            System.out.println("Library benchmark: "+count+" records, six distinct 960000-byte payloads, initial "+initial+
                " ms, repeat "+repeat+" ms; loopback, not physical Wi-Fi");
        }finally{
            if(a!=null)a.stop();if(b!=null)b.stop();aw.shutdownNow();bw.shutdownNow();
            try(var files=Files.walk(area)){for(Path f:files.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(f);}
        }
    }
    public static void main(String[] args)throws Exception{
        if(args.length==1)benchmark(Integer.parseInt(args[0]));else run();
    }
}
