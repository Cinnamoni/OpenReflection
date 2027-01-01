// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.graphics.*;
import android.content.*;
import io.flutter.plugin.common.MethodCall;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.util.*;
import java.util.concurrent.*;
import org.json.*;

import static org.openreflection.handoff.DesktopImageDecoder.*;
import static org.openreflection.handoff.DesktopFiles.*;
import static org.openreflection.handoff.DesktopProtocol.*;
import static org.openreflection.handoff.DesktopRenderService.*;

/** Isolated synthetic backend smoke checks and the preview transport benchmark. */
final class DesktopHostTests {
    private final DesktopHost studio;
    private final File home,cache;
    DesktopHostTests(DesktopHost studio){
        this.studio=studio;this.home=studio.home;this.cache=studio.cache;
    }
    // Rendezvous verifies the actual independent range partition count, not
    // merely the settings readback. Nested work is serial and joins normally.
    private static void verifyCpuRanges(int threads)throws Exception{
        verifyCpuRanges(threads,1920000);
        verifyCpuRanges(Math.min(threads,4),480000);
    }
    private static void verifyCpuRanges(int threads,long work)throws Exception{
        var entered=new CountDownLatch(threads);
        var seen=ConcurrentHashMap.<Thread>newKeySet();
        int[] visited=new int[16];
        RenderWorkers.ranges(16,work,(start,end)->{
            seen.add(Thread.currentThread());
            entered.countDown();
            try{
                if(!entered.await(10,TimeUnit.SECONDS))throw new AssertionError("CPU range workers did not enter");
            }catch(InterruptedException interrupted){
                Thread.currentThread().interrupt();throw new CancellationException();
            }
            for(int i=start;i<end;i++)visited[i]++;
            RenderWorkers.ranges(2,240000,(nestedStart,nestedEnd)->{
                if(nestedStart!=0||nestedEnd!=2)throw new AssertionError("Nested range oversubscribed");
            });
        });
        if(seen.size()!=threads||Arrays.stream(visited).anyMatch(n->n!=1))
            throw new AssertionError("CPU range concurrency or partition coverage");
    }

    private static void testDesktopRenderStages(){
        // Odd band heights and dark coloured areas crossing every seam.
        int w=1200,h=811;
        int[] source=new int[w*h];
        Random random=new Random(189);
        for(int i=0;i<source.length;i++)source[i]=0xff281418+(random.nextInt()&0x1f1f1f);
        RenderWorkers.desktopBudget(false,1);
        boolean[] expected=SkipperHybrid.shadowInterior(source,w);
        int[] lifted=source.clone();
        SkipperShadowLift.apply(source,lifted,w,100,expected);
        RenderWorkers.desktopBudget(false,0);
        boolean[] actual=SkipperHybrid.shadowInterior(source,w);
        int[] parallel=source.clone();
        SkipperShadowLift.apply(source,parallel,w,100,actual);
        if(!Arrays.equals(actual,expected)||!Arrays.equals(lifted,parallel))
            throw new AssertionError("Desktop shadow band seam");

        int[] pixels={0x00123456,0x7faabbcc,0xff001122,0xffffffff,0x01ff007f,0};
        Bitmap bitmap=Bitmap.createBitmap(pixels,3,2,Bitmap.Config.ARGB_8888);
        int[] copy=new int[6];
        bitmap.getPixels(copy,0,3,0,0,3,2);
        if(!Arrays.equals(copy,pixels))throw new AssertionError("Straight ARGB transfer");
        bitmap.setPixels(pixels,1,3,0,0,2,2);
        bitmap.getPixels(copy,0,2,0,0,2,2);
        if(copy[0]!=pixels[1]||copy[1]!=pixels[2]||copy[2]!=pixels[4]||copy[3]!=pixels[5])
            throw new AssertionError("Strided ARGB transfer");
        bitmap.recycle();
    }

    private void testDesktopCpuPreferences()throws Exception{
        var mode=studio.prefs().getString("renderBudget","Balanced");
        if(studio.cpuLimit()!=0||studio.cpuEffective()!=RenderWorkers.desktopMaximumThreads())
            throw new AssertionError("Initial CPU auto budget");
        try{
            for(int value:new int[]{1,2,3,4,0}){
                var status=(Map<?,?>)studio.invoke(new MethodCall("saveDesktopCpuBudget",value));
                int maximum=RenderWorkers.desktopMaximumThreads();
                int expected=value==0?maximum:Math.min(value,maximum);
                if(!Integer.valueOf(value).equals(status.get("limit"))||
                   !Integer.valueOf(expected).equals(status.get("effective")))
                    throw new AssertionError("CPU preference or hardware bound");
                var settings=(Map<?,?>)studio.invoke(new MethodCall("settings",null));
                if(!status.equals(settings.get("desktopCpuBudget")))
                    throw new AssertionError("CPU settings readback");
                verifyCpuRanges(expected);
            }
            studio.invoke(new MethodCall("saveDesktopCpuBudget",3));
            for(Object invalid:List.of(-1,5,100,2.5,"2")){
                try{
                    studio.invoke(new MethodCall("saveDesktopCpuBudget",invalid));
                    throw new AssertionError("Invalid CPU limit accepted");
                }catch(IllegalArgumentException expected){/* preserve cap */}
            }
            if(studio.cpuLimit()!=3||!Files.readString(studio.desktopCpuFile().toPath()).equals("3"))
                throw new AssertionError("Invalid CPU limit replaced preference");
            studio.invoke(new MethodCall("setRenderBudget","Power saving"));
            if(studio.cpuEffective()!=Math.min(2,RenderWorkers.desktopMaximumThreads()))
                throw new AssertionError("Power saving CPU cap");
            verifyCpuRanges(studio.cpuEffective());
            studio.invoke(new MethodCall("saveDesktopCpuBudget",1));
            verifyCpuRanges(1);
            studio.invoke(new MethodCall("setRenderBudget","Performance"));
            verifyCpuRanges(1);
            studio.invoke(new MethodCall("saveDesktopCpuBudget",3));
            var fresh=new DesktopHost(home);
            try{
                if(fresh.cpuLimit()!=3||fresh.cpuEffective()!=Math.min(3,RenderWorkers.desktopMaximumThreads()))
                    throw new AssertionError("Startup CPU preference");
                verifyCpuRanges(fresh.cpuEffective());
            }finally{fresh.worker.shutdownNow();}
            write(studio.desktopCpuFile(),"broken".getBytes(StandardCharsets.UTF_8));
            var malformed=new DesktopHost(home);
            try{
                if(malformed.cpuLimit()!=0||malformed.cpuEffective()!=RenderWorkers.desktopMaximumThreads())
                    throw new AssertionError("Malformed CPU preference fallback");
            }finally{malformed.worker.shutdownNow();}
            FrameTools.superseded.set(()->true);
            try{
                RenderWorkers.ranges(16,240000,(start,end)->{throw new AssertionError("Cancelled CPU range ran");});
                throw new AssertionError("Cancelled CPU range completed");
            }catch(CancellationException expected){/* no work started */}
            finally{FrameTools.superseded.remove();}
            verifyCpuRanges(RenderWorkers.desktopMaximumThreads());
        }finally{
            studio.invoke(new MethodCall("saveDesktopCpuBudget",0));
            studio.invoke(new MethodCall("setRenderBudget",mode));
        }
    }

    private static void archiveLinkSelfTest(Path base)throws Exception{
        Path fixture=Files.createTempDirectory(base,"workspace-archive-link-"),
            outside=Files.createDirectory(fixture.resolve("outside")),root=fixture.resolve("workspace");
        var host=new DesktopHost(root.toFile());
        Path link=root.resolve("projects"),archive=fixture.resolve("fixture.zip"),export=fixture.resolve("export.zip");
        // All paths are disposable, including the deliberately linked target.
        // A directory junction supplies the Windows fixture if symlinks need
        // developer-mode privileges on the hosted runner.
        try{
            Files.createSymbolicLink(link,outside.toAbsolutePath());
        }catch(IOException|UnsupportedOperationException unavailable){
            if(!System.getProperty("os.name","").startsWith("Windows"))throw unavailable;
            Process junction=new ProcessBuilder("cmd.exe","/c","mklink","/J",link.toString(),outside.toString())
                .redirectErrorStream(true).start();
            junction.getInputStream().readAllBytes();
            if(junction.waitFor()!=0)throw new IOException("Could not create archive test junction",unavailable);
        }
        try{
            Path existing=outside.resolve("1234567890123.png"),incoming=outside.resolve("1234567890124.png");
            byte[] sentinel={12,34,56};
            Files.write(existing,sentinel);Files.write(export,sentinel);
            try(var zip=new java.util.zip.ZipOutputStream(Files.newOutputStream(archive))){
                for(String name:List.of("settings/data.json","projects/1234567890124.png",
                                        "projects/1234567890124.json","OpenReflection-v1")){
                    zip.putNextEntry(new java.util.zip.ZipEntry(name));
                    if(name.equals("settings/data.json"))zip.write("{}".getBytes(StandardCharsets.UTF_8));
                    else if(name.endsWith(".json"))zip.write("{\"edit\":{}}".getBytes(StandardCharsets.UTF_8));
                    else if(name.endsWith(".png"))zip.write(bitmapPng(Bitmap.createBitmap(2,2,Bitmap.Config.ARGB_8888)));
                    zip.closeEntry();
                }
            }
            if(!Files.isSameFile(link, outside))throw new AssertionError("Archive test link not connected");
            try{
                host.invoke(new MethodCall("workspaceRestore",List.of("projects"),List.of(archive.toString())));
                throw new AssertionError("Archive restore followed a linked project folder");
            }catch(IOException expected){}
            if(Files.exists(incoming)||!Arrays.equals(sentinel,Files.readAllBytes(existing)))
                throw new AssertionError("Rejected archive restore modified outside workspace");
            try{
                host.invoke(new MethodCall("workspaceSave",null,List.of(export.toString())));
                throw new AssertionError("Archive backup followed a linked project folder");
            }catch(IOException expected){}
            if(!Arrays.equals(sentinel,Files.readAllBytes(export)))
                throw new AssertionError("Rejected archive backup replaced prior file");
            // A media link unrelated to the explicitly selected restore group
            // must not prevent restoring settings alone.
            if(!Boolean.TRUE.equals(host.invoke(new MethodCall("workspaceRestore",List.of("settings"),List.of(archive.toString())))))
                throw new AssertionError("Independent settings-only restore blocked");
        }finally{Files.delete(link);host.shutdownWorker();}
        System.out.println("Windows workspace archive: linked media backup/restore rejected, settings-only restore preserved");
    }

    private static void acceptedTapHistorySelfTest(Path base)throws Exception{
        Path root=Files.createTempDirectory(base,"tap-history-");
        var host=new DesktopHost(root.toFile());
        var entered=new CountDownLatch(1);
        var release=new CountDownLatch(1);
        Thread tapThread=null;
        try{
            host.prefs().edit().putInt("sentLimit",1).commit();
            byte[] exported=Studio.chart(),accepted=exported.clone();
            accepted[0]=(byte)(Photo.codes[1]*17);
            if(Arrays.equals(exported,accepted))throw new AssertionError("Distinct tap fixture");
            var earlier=host.worker.submit(()->{
                entered.countDown();
                if(!release.await(10,TimeUnit.SECONDS))throw new AssertionError("History gate timeout");
                host.libraryStore().record(false,exported,new JSONObject().put("frame","file"));
                return null;
            });
            if(!entered.await(10,TimeUnit.SECONDS))throw new AssertionError("History worker did not reach gate");
            var callback=new FutureTask<Void>(()->{
                host.transfers.acceptedTap("{\"project\":\"123456789012\"}").record(accepted);
                return null;
            });
            tapThread=new Thread(callback,"TapHistorySelfTest");
            tapThread.start();
            long deadline=System.nanoTime()+TimeUnit.SECONDS.toNanos(10);
            while(!callback.isDone()&&tapThread.getState()!=Thread.State.WAITING&&System.nanoTime()<deadline)
                Thread.sleep(1);
            if(callback.isDone()||tapThread.getState()!=Thread.State.WAITING||host.libraryStore().list(false).length!=0)
                throw new AssertionError("Accepted tap bypassed the occupied studio worker");
            release.countDown();
            earlier.get(10,TimeUnit.SECONDS);
            callback.get(10,TimeUnit.SECONDS);
            File[] sent=host.libraryStore().list(false);
            if(sent.length!=1||!Arrays.equals(accepted,Studio.read(sent[0])))
                throw new AssertionError("Accepted tap must retain the latest immutable artwork");
            JSONObject metadata=LibraryStore.read(LibraryStore.meta(sent[0]));
            if(!"skipper".equals(metadata.optString("frame"))||!"123456789012".equals(metadata.optString("project")))
                throw new AssertionError("Accepted tap lost its captured edit identity");
            host.prefs().edit().putBoolean("keep",false).commit();
            host.transfers.acceptedTap("{}").record(exported);
            if(host.libraryStore().list(false).length!=1||!Arrays.equals(accepted,Studio.read(sent[0])))
                throw new AssertionError("Disabled Sent history must not record the next tap");
            System.out.println("Windows tap history: accepted frame recorded after queued library work; history limit and opt-out preserved");
        }finally{
            release.countDown();
            if(tapThread!=null)tapThread.join(10000);
            host.worker.submit(()->{}).get(10,TimeUnit.SECONDS);
            host.shutdownWorker();
            try(var files=Files.walk(root)){
                for(Path path:files.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(path);
            }
        }
    }

    private static void damagedHistorySelfTest(Path base)throws Exception{
        Path root=Files.createTempDirectory(base,"damaged-history-");
        try{
            var store=new LibraryStore(root.toFile(),new SharedPreferences(root.resolve("preferences.json").toFile()));
            byte[] first=Studio.chart(), second=first.clone();
            second[0]=(byte)(Photo.codes[1]*17);
            if(Arrays.equals(first,second))throw new AssertionError("Distinct history fixtures");
            String original=store.record(false,first,new JSONObject());
            File older=store.image(false,original),sidecar=LibraryStore.meta(older);
            byte[] damaged="{broken metadata".getBytes(StandardCharsets.UTF_8);
            Files.write(sidecar.toPath(),damaged);
            String same=store.record(false,first,new JSONObject());
            String different=store.record(false,second,new JSONObject());
            if(store.list(false).length!=3||
                !Arrays.equals(first,Studio.read(older))||
                !Arrays.equals(first,Studio.read(store.image(false,same)))||
                !Arrays.equals(second,Studio.read(store.image(false,different)))||
                !Arrays.equals(damaged,Files.readAllBytes(sidecar.toPath())))
                throw new AssertionError("Damaged history prevented independent delivery records");
            if(!LibraryStore.read(LibraryStore.meta(store.image(false,same))).has("hash")||
                !LibraryStore.read(LibraryStore.meta(store.image(false,different))).has("hash"))
                throw new AssertionError("New history metadata was not saved");
            System.out.println("Windows history: damaged metadata does not prevent subsequent records; exact pixels and damaged sidecar preserved");
            // A favorite's content-addressed filename can still match even
            // when its packed pixels fail the CRC check. The approved raw
            // image remains sufficient for a new independent Sent record.
            byte[] third=first.clone();third[0]=(byte)(Photo.codes[2]*17);
            if(Arrays.equals(third,first)||Arrays.equals(third,second))throw new AssertionError("Distinct favorite fixture");
            String favoriteId=store.record(true,third,new JSONObject());
            File favorite=store.image(true,favoriteId),favoriteMeta=LibraryStore.meta(favorite);
            byte[] originalMeta=Files.readAllBytes(favoriteMeta.toPath());
            byte[] corruptPixels=Files.readAllBytes(favorite.toPath());corruptPixels[0]^=1;
            Files.write(favorite.toPath(),corruptPixels);
            String fresh=store.record(false,third,new JSONObject());
            String repeat=store.record(false,third,new JSONObject());
            if(store.list(false).length!=5||!Arrays.equals(third,Studio.read(store.image(false,fresh)))||
                !Arrays.equals(third,Studio.read(store.image(false,repeat)))||
                !Arrays.equals(corruptPixels,Files.readAllBytes(favorite.toPath()))||
                !Arrays.equals(originalMeta,Files.readAllBytes(favoriteMeta.toPath())))
                throw new AssertionError("Damaged matching favorite prevented new history or was overwritten");
            System.out.println("Windows history: damaged matching favorite cannot block new and repeated deliveries; original favorite preserved");
        }finally{
            try(var files=Files.walk(root)){
                for(Path path:files.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(path);
            }
        }
    }
    private static void damagedFavoriteRecoverySelfTest(Path base)throws Exception{
        Path root=Files.createTempDirectory(base,"damaged-favorite-");
        try{
            var store=new LibraryStore(root.toFile(),new SharedPreferences(root.resolve("preferences.json").toFile()));
            String project="1234567890123456";
            new Projects(root.toFile()).save(project,Bitmap.createBitmap(2,2,Bitmap.Config.ARGB_8888),"{}",null);
            byte[] first=Studio.chart(),second=first.clone();
            second[0]=(byte)(Photo.codes[1]*17);
            JSONObject details=new JSONObject().put("project",project);
            String a=store.record(true,first,details),b=store.record(true,second,details);
            File damagedFile=store.image(true,b),sidecar=LibraryStore.meta(damagedFile);
            byte[] original=Files.readAllBytes(sidecar.toPath()),damaged="{broken metadata".getBytes(StandardCharsets.UTF_8);
            Files.write(sidecar.toPath(),damaged);
            // An unknown association must never remove protection from a project.
            String aToken=store.trash("favorite",a);
            if(store.image(true,a).exists()||!store.tags().getJSONObject(project).optBoolean("star"))
                throw new AssertionError("Damaged peer caused incorrect favorite trash or removed project protection");
            store.restore(aToken,false);
            if(!Arrays.equals(first,Studio.read(store.image(true,a))))throw new AssertionError("Valid favorite restore");
            String bToken=store.trash("favorite",b);
            if(damagedFile.exists()||sidecar.exists())throw new AssertionError("Damaged favorite remained active");
            store.restore(bToken,false);
            if(!Arrays.equals(second,Studio.read(damagedFile))||
                !Arrays.equals(damaged,Files.readAllBytes(sidecar.toPath()))||
                store.deleted(false).length()!=0||!store.tags().getJSONObject(project).optBoolean("star"))
                throw new AssertionError("Damaged favorite recovery lost data or protection");
            Files.write(sidecar.toPath(),original);
            store.trash("favorite",a);store.trash("favorite",b);
            if(store.tags().getJSONObject(project).optBoolean("star"))
                throw new AssertionError("Last known favorite no longer clears project protection");
            System.out.println("Windows favorite recovery: damaged metadata survives trash and restore; uncertain project protection retained");
        }finally{
            try(var files=Files.walk(root)){
                for(Path path:files.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(path);
            }
        }
    }
    private static void malformedPhotoIndexSelfTest(Path base)throws Exception{
        Path root=Files.createTempDirectory(base,"malformed-photo-index-");
        try{
            var store=new LibraryStore(root.toFile(),new SharedPreferences(root.resolve("preferences.json").toFile()));
            byte[] raw=Studio.chart();
            String valid=store.record(false,raw,new JSONObject().put("frame","file").put("album","Test"));
            var damaged=new LinkedHashMap<String,byte[]>();
            for(int variant=0;variant<7;variant++){
                String id=store.record(false,raw,new JSONObject());
                File sidecar=LibraryStore.meta(store.image(false,id));
                JSONObject info=LibraryStore.read(sidecar);
                switch(variant){
                    case 0:info.put("date","unknown");break;
                    case 1:info.put("date",8640000000000001L);break;
                    case 2:info.remove("date");break;
                    case 3:info.put("date",1.25);break;
                    case 4:info.put("frame",8);break;
                    case 5:info.put("hash",new JSONArray().put("not a hash"));break;
                    case 6:info.put("album",new JSONObject().put("invalid",true));break;
                }
                byte[] data=info.toString().getBytes(StandardCharsets.UTF_8);
                Files.write(sidecar.toPath(),data);damaged.put(id,data);
            }
            JSONArray rows=new JSONObject(store.index()).getJSONArray("photos");
            if(rows.length()!=8)throw new AssertionError("Malformed sidecar hid active artwork");
            for(int i=0;i<rows.length();i++){
                JSONObject row=rows.getJSONObject(i);
                String id=row.getString("id");
                Object date=row.get("date");
                if(!(date instanceof Integer||date instanceof Long)||row.getLong("date")<0||
                    row.getLong("date")>8640000000000000L)throw new AssertionError("Invalid Library index date");
                File image=store.image(false,id);
                if(!Arrays.equals(raw,Studio.read(image)))throw new AssertionError("Index altered packed artwork");
                if(damaged.containsKey(id)){
                    if(row.has("hash")||row.has("album")||row.has("frame")||
                        row.getLong("date")!=image.lastModified()||
                        !Arrays.equals(damaged.get(id),Files.readAllBytes(LibraryStore.meta(image).toPath())))
                        throw new AssertionError("Malformed sidecar leaked into index or was rewritten");
                }else if(!id.equals(valid)||!"file".equals(row.getString("frame"))||
                    !"Test".equals(row.getString("album"))||!row.has("hash"))
                    throw new AssertionError("Valid photo metadata changed");
            }
            // An invalid project field is unknown, and must not throw after
            // a favourite has already moved into or out of recovery.
            String favorite=store.record(true,raw,new JSONObject());
            File sidecar=LibraryStore.meta(store.image(true,favorite));
            byte[] invalidProject=LibraryStore.read(sidecar).put("project",12345).toString().getBytes(StandardCharsets.UTF_8);
            Files.write(sidecar.toPath(),invalidProject);
            String token=store.trash("favorite",favorite);
            store.restore(token,false);
            if(!Arrays.equals(invalidProject,Files.readAllBytes(sidecar.toPath()))||
                !Arrays.equals(raw,Studio.read(store.image(true,favorite))))
                throw new AssertionError("Malformed project association was not recovered intact");
            System.out.println("Windows Library: malformed typed metadata retained without hiding valid photos or interrupting recovery");
        }finally{
            try(var files=Files.walk(root)){
                for(Path path:files.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(path);
            }
        }
    }
    private static void damagedTrashManifestSelfTest(Path base)throws Exception{
        Path root=Files.createTempDirectory(base,"damaged-trash-");
        try{
            var store=new LibraryStore(root.toFile(),new SharedPreferences(root.resolve("preferences.json").toFile()));
            byte[] raw=Studio.chart();
            String badId=store.record(false,raw,new JSONObject()),bad=store.trash("sent",badId);
            String badOldId=store.record(false,raw,new JSONObject()),badOld=store.trash("sent",badOldId);
            String validId=store.record(false,raw,new JSONObject()),valid=store.trash("sent",validId);
            String expiredId=store.record(false,raw,new JSONObject()),expired=store.trash("sent",expiredId);
            String active=store.record(false,raw,new JSONObject());
            Path bin=root.resolve("recently-deleted"),badManifest=bin.resolve(bad).resolve("manifest"),
                oldManifest=bin.resolve(badOld).resolve("manifest"),expiredManifest=bin.resolve(expired).resolve("manifest");
            byte[] malformed="{broken manifest".getBytes(StandardCharsets.UTF_8);
            Files.write(badManifest,malformed);
            long old=System.currentTimeMillis()-8L*86400000;
            // Syntactically valid but missing the record kind: its apparent
            // age must never authorize automatic permanent deletion.
            byte[] invalidOld=new JSONObject().put("id",badOldId).put("date",old).toString().getBytes(StandardCharsets.UTF_8);
            Files.write(oldManifest,invalidOld);
            LibraryStore.write(expiredManifest.toFile(),LibraryStore.read(expiredManifest.toFile()).put("date",old));
            JSONObject indexed=new JSONObject(store.index());
            JSONArray trash=indexed.getJSONArray("trash"),photos=indexed.getJSONArray("photos");
            if(trash.length()!=1||!valid.equals(trash.getJSONObject(0).getString("token"))||
                photos.length()!=1||!active.equals(photos.getJSONObject(0).getString("id"))||
                Files.exists(bin.resolve(expired))||!Arrays.equals(malformed,Files.readAllBytes(badManifest))||
                !Arrays.equals(invalidOld,Files.readAllBytes(oldManifest))||
                !Arrays.equals(raw,Studio.read(bin.resolve(bad).resolve(badId).toFile()))||
                !Arrays.equals(raw,Studio.read(bin.resolve(badOld).resolve(badOldId).toFile())))
                throw new AssertionError("Damaged trash manifest blocked Library or lost recovery data");
            store.restore(valid,false);
            if(!Arrays.equals(raw,Studio.read(store.image(false,validId)))||store.deleted(false).length()!=0)
                throw new AssertionError("Valid restore after damaged trash index");
            System.out.println("Windows trash: malformed manifests retained, valid Library/restore and expiry preserved");
        }finally{
            try(var files=Files.walk(root)){
                for(Path path:files.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(path);
            }
        }
    }
    private void testStartupPreferences()throws Exception{
        Path source=Files.createTempDirectory(home.toPath(),"startup-settings-");
        var host=new DesktopHost(source.toFile());
        try{
            var fresh=(Map<?,?>)host.invoke(new MethodCall("settings",null));
            if(!DerivedTableBank.REFINED.equals(fresh.get("derivativeBasePreference"))||
                !DerivedTableBank.REFINED.equals(fresh.get("derivativeBase"))||
                !Boolean.TRUE.equals(fresh.get("startupAnimation"))||
                !Boolean.TRUE.equals(host.invoke(new MethodCall("claimLaunchAnimation",null))))
                throw new AssertionError("Default derivative and startup preferences");
            if(!Boolean.TRUE.equals(host.invoke(new MethodCall("setDerivativeBase",DerivedTableBank.AUTOMATIC)))||
                !Boolean.TRUE.equals(host.invoke(new MethodCall("setting",Map.of("key","startupAnimation","value",false)))))
                throw new AssertionError("Preference save");
            var reopened=new DesktopHost(source.toFile());
            try{
                var saved=(Map<?,?>)reopened.invoke(new MethodCall("settings",null));
                if(!DerivedTableBank.AUTOMATIC.equals(saved.get("derivativeBasePreference"))||
                    !Skipper.NAME.equals(saved.get("derivativeBase"))||
                    !Boolean.FALSE.equals(saved.get("startupAnimation"))||
                    !Boolean.FALSE.equals(reopened.invoke(new MethodCall("claimLaunchAnimation",null)))||
                    !fresh.get("animationMode").equals(saved.get("animationMode")))
                    throw new AssertionError("Explicit choices retained after restart");
                var archive=new ByteArrayOutputStream();
                new WorkspaceArchive(reopened.home,reopened.home,reopened.cache,reopened.prefs()).save(archive);
                var restored=new DesktopHost(Files.createTempDirectory(home.toPath(),"startup-restore-").toFile());
                try{
                    new WorkspaceArchive(restored.home,restored.home,restored.cache,restored.prefs())
                        .restore(new ByteArrayInputStream(archive.toByteArray()),List.of("settings"));
                    if(!Boolean.FALSE.equals(restored.invoke(new MethodCall("claimLaunchAnimation",null))))
                        throw new AssertionError("Startup preference archive round trip");
                }finally{restored.shutdownWorker();}
                if(!Boolean.TRUE.equals(reopened.invoke(new MethodCall("setting",Map.of("key","startupAnimation","value",true))))||
                    !Boolean.TRUE.equals(reopened.invoke(new MethodCall("claimLaunchAnimation",null))))
                    throw new AssertionError("Startup animation re-enabled");
            }finally{reopened.shutdownWorker();}
        }finally{host.shutdownWorker();}
    }
    private void testFastBluetoothPreference()throws Exception{
        Path root=Files.createTempDirectory(home.toPath(),"fast-bluetooth-settings-");
        var host=new DesktopHost(root.toFile());
        try{
            var fresh=(Map<?,?>)host.invoke(new MethodCall("settings",null));
            if(!Boolean.FALSE.equals(fresh.get("adaptiveBle")) ||
                !Boolean.TRUE.equals(host.invoke(new MethodCall("setting",Map.of("key","adaptiveBle","value",true)))))
                throw new AssertionError("Adaptive pacing must be opt-in");
            if(!Boolean.FALSE.equals(fresh.get("fast"))||host.prefs().contains("fast"))
                throw new AssertionError("Fast Bluetooth must default to reliable writes");
            if(!Boolean.TRUE.equals(host.invoke(new MethodCall("setting",Map.of("key","fast","value",true)))))
                throw new AssertionError("Fast Bluetooth preference save");
            var reopened=new DesktopHost(root.toFile());
            try{
                if(!Boolean.TRUE.equals(((Map<?,?>)reopened.invoke(new MethodCall("settings",null))).get("fast")))
                    throw new AssertionError("Fast Bluetooth enable did not survive restart");
                if(!Boolean.TRUE.equals(((Map<?,?>)reopened.invoke(new MethodCall("settings",null))).get("adaptiveBle")))
                    throw new AssertionError("Adaptive pacing did not survive restart");
                if(!Boolean.TRUE.equals(reopened.invoke(new MethodCall("setting",Map.of("key","fast","value",false)))))
                    throw new AssertionError("Fast Bluetooth preference disable");
            }finally{reopened.shutdownWorker();}
            var disabled=new DesktopHost(root.toFile());
            try{
                if(!Boolean.FALSE.equals(((Map<?,?>)disabled.invoke(new MethodCall("settings",null))).get("fast")))
                    throw new AssertionError("Reliable mode did not survive restart");
            }finally{disabled.shutdownWorker();}
        }finally{host.shutdownWorker();}
    }
    void selfTest()throws Exception{
        testStartupPreferences();
        testFastBluetoothPreference();
        malformedPhotoIndexSelfTest(home.toPath());
        damagedTrashManifestSelfTest(home.toPath());
        damagedFavoriteRecoverySelfTest(home.toPath());
        acceptedTapHistorySelfTest(home.toPath());
        damagedHistorySelfTest(home.toPath());
        android.util.WorkspaceJournal.selfTest(home.toPath());
        WindowsTap.selfTest();
        LibrarySyncCheck.run();
        DesktopStorage.selfTest(home.toPath());
        archiveLinkSelfTest(home.toPath());
        Path seed=Files.createTempDirectory(home.toPath(),"appearance-");
        Path root=seed.resolve("OpenReflection");
        for(int pass=0;pass<3;pass++){
            try(var store=DesktopStorage.open(root,seed)){
                var host=new DesktopHost(store.home.toFile(),store.cache.toFile(),store);
                try{
                    String data=(String)host.invoke(new MethodCall("desktopVisual",null));
                    if(pass==2){
                        if(data!=null)throw new AssertionError("Existing workspace must retain shared appearance");
                    }else if(!"Fluent System".equals(new JSONObject(data).getString("style"))){
                        throw new AssertionError("New workspace must persist Fluent System");
                    }
                }finally{host.shutdownWorker();}
            }
            if(pass==1)Files.delete(root.resolve("desktop-visual.json"));
        }
        testDesktopCpuPreferences();
        testDesktopRenderStages();
        DesktopPreviewReply.selfTest(DesktopProtocol::encode);
        verifyPreviewReplyWire();
        verifyCollageArchive();
        var framed=new ByteArrayInputStream(("{\"method\":\"design\",\"binaryInput\":3}\nA\nB{\"id\":2}\n").getBytes(StandardCharsets.UTF_8));
        if(!Arrays.equals((byte[])decode(readRequest(framed).get("args")),new byte[]{65,10,66})||
            readRequest(framed).getInt("id")!=2||readRequest(framed)!=null)
            throw new AssertionError("Binary command framing");
        DesktopArtworkCache.selfTest();
        for(int type:new int[]{java.awt.image.BufferedImage.TYPE_3BYTE_BGR,java.awt.image.BufferedImage.TYPE_4BYTE_ABGR}){
            var test=new java.awt.image.BufferedImage(127,91,type);
            var random=new Random(22);
            for(int y=0;y<91;y++)for(int x=0;x<127;x++)test.setRGB(x,y,random.nextInt());
            var original=Bitmap.createBitmap(test.getRGB(0,0,127,91,null,0,127),127,91,Bitmap.Config.ARGB_8888);
            for(int size:new int[]{55,127}){
                int height=size==55?43:91;
                if(!Arrays.equals(bitmapPng(Bitmap.createScaledBitmap(original,size,height,true)),
                    bitmapPng(Bitmap.fromDecoded(test,size,height))))throw new AssertionError("Decode pixel parity");
            }
        }
        for(int gib:new int[]{8,64,128,0,32}){
            if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("saveDesktopDiskGiB",gib)))||
                studio.diskBudget()!=gib||studio.cacheBudget()!=gib)throw new AssertionError("Disk budget round trip");
        }
        try{studio.invoke(new MethodCall("saveDesktopDiskGiB",129));throw new AssertionError("Disk budget accepted");}
        catch(IllegalArgumentException expected){}
        studio.invoke(new MethodCall("clearDesktopDiskCache",null));
        if(!Integer.valueOf(512).equals(studio.invoke(new MethodCall("desktopCacheMiB",null))))
            throw new AssertionError("Default desktop cache budget");
        for(int mib:new int[]{256,512,1024,2048,4096,16,32,64,128}){
            if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("saveDesktopCacheMiB",mib)))||
                !Integer.valueOf(mib).equals(studio.invoke(new MethodCall("desktopCacheMiB",null))))
                throw new AssertionError("Desktop cache budget round trip");
        }
        for(Object invalid:List.of(-1,0,129,32.5,"64")){
            try{
                studio.invoke(new MethodCall("saveDesktopCacheMiB",invalid));
                throw new AssertionError("Invalid cache budget accepted");
            }catch(IllegalArgumentException expected){/* Preserve valid value. */}
        }
        if(!Integer.valueOf(128).equals(studio.invoke(new MethodCall("desktopCacheMiB",null))))
            throw new AssertionError("Invalid cache budget replaced preference");
        write(new File(home,"desktop-cache-budget.txt"),"broken".getBytes(StandardCharsets.UTF_8));
        if(!Integer.valueOf(32).equals(studio.invoke(new MethodCall("desktopCacheMiB",null))))
            throw new AssertionError("Malformed desktop cache budget");
        var visual=new JSONObject().put("style","Fluent System").put("density","Compact").put("systemAccent",true);
        if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("saveDesktopVisual",visual.toString())))
            ||!new JSONObject((String)studio.invoke(new MethodCall("desktopVisual",null))).similar(visual))
            throw new AssertionError("Desktop appearance round trip");
        for(boolean enabled:new boolean[]{true,false}){
            visual.put("mica",enabled);
            if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("saveDesktopVisual",visual.toString())))||
                !new JSONObject((String)studio.invoke(new MethodCall("desktopVisual",null))).similar(visual))
                throw new AssertionError("Desktop Mica round trip: "+enabled);
        }
        try{
            var invalidVisual=new JSONObject(visual.toString()).put("mica","true");
            studio.invoke(new MethodCall("saveDesktopVisual",invalidVisual.toString()));
            throw new AssertionError("Invalid Mica setting accepted");
        }catch(IllegalArgumentException expected){/* Preserve the last valid appearance. */}
        if(!new JSONObject((String)studio.invoke(new MethodCall("desktopVisual",null))).similar(visual))
            throw new AssertionError("Invalid Mica setting replaced appearance");
        var layout=new JSONObject().put("navigationWidth",220).put("inspectorWidth",400)
            .put("navigationVisible",true).put("inspectorVisible",false).put("filmstripVisible",true);
        layout.put("custom",new JSONObject(layout.toString()));
        layout.put("groups",new JSONObject().put("Profile",false).put("Advanced",true));
        if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("saveDesktopLayout",layout.toString()))))
            throw new AssertionError("Desktop layout save");
        String saved=(String)studio.invoke(new MethodCall("desktopLayout",null));
        if(!new JSONObject(saved).similar(layout))throw new AssertionError("Desktop layout restore");
        try{
            studio.invoke(new MethodCall("saveDesktopLayout",layout.put("navigationWidth",1).toString()));
            throw new AssertionError("Invalid desktop layout accepted");
        }catch(IllegalArgumentException expected){/* Preserve last valid layout. */}
        if(!saved.equals(studio.invoke(new MethodCall("desktopLayout",null))))throw new AssertionError("Invalid layout replaced preferences");
        layout.put("navigationWidth",220).put("filmstripHeight",116);
        studio.invoke(new MethodCall("saveDesktopLayout",layout.toString()));
        try{
            studio.invoke(new MethodCall("saveDesktopLayout",layout.put("filmstripHeight",999).toString()));
            throw new AssertionError("Invalid strip height accepted");
        }catch(IllegalArgumentException expected){}
        if(new JSONObject((String)studio.invoke(new MethodCall("desktopLayout",null))).getInt("filmstripHeight")!=116)
            throw new AssertionError("Invalid strip height replaced the saved size");
        var toolbar=new JSONObject().put("visible",false).put("order",new JSONArray(List.of("grid","open")));
        if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("saveDesktopToolbar",toolbar.toString()))))
            throw new AssertionError("Toolbar preferences save");
        var toolbarHost=new DesktopHost(home);
        try{
            if(!toolbar.similar(new JSONObject((String)toolbarHost.invoke(new MethodCall("desktopToolbar",null)))))
                throw new AssertionError("Toolbar preferences restart");
            try{
                toolbarHost.invoke(new MethodCall("saveDesktopToolbar",new JSONObject().put("visible",true)
                    .put("order",new JSONArray(List.of("open","open"))).toString()));
                throw new AssertionError("Duplicate toolbar entries accepted");
            }catch(IllegalArgumentException expected){/* Preserve valid preferences. */}
            if(!toolbar.similar(new JSONObject((String)toolbarHost.invoke(new MethodCall("desktopToolbar",null)))))
                throw new AssertionError("Invalid toolbar replaced preferences");
        }finally{toolbarHost.worker.shutdownNow();}
        var favourites=new JSONArray(List.of("open","grid","auto"));
        if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("saveDesktopFavouriteCommands",favourites.toString()))))
            throw new AssertionError("Favourite command save");
        var favouriteHost=new DesktopHost(home);
        try{
            if(!favourites.similar(new JSONArray((String)favouriteHost.invoke(new MethodCall("desktopFavouriteCommands",null)))))
                throw new AssertionError("Favourite commands restart");
            for(var invalid:List.of(new JSONArray(List.of("open","open")),new JSONArray(List.of("favouriteCommands")))){
                try{
                    favouriteHost.invoke(new MethodCall("saveDesktopFavouriteCommands",invalid.toString()));
                    throw new AssertionError("Invalid favourite commands accepted");
                }catch(IllegalArgumentException expected){/* Preserve existing favourites. */}
            }
            if(!favourites.similar(new JSONArray((String)favouriteHost.invoke(new MethodCall("desktopFavouriteCommands",null)))))
                throw new AssertionError("Invalid favourite commands replaced preferences");
        }finally{favouriteHost.worker.shutdownNow();}
        var shortcutBindings=new JSONObject().put("open","Ctrl+Shift+O").put("help","Off");
        if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("saveDesktopShortcuts",shortcutBindings.toString()))))
            throw new AssertionError("Desktop shortcut save");
        var shortcutHost=new DesktopHost(home);
        try{
            if(!shortcutBindings.similar(new JSONObject((String)shortcutHost.invoke(new MethodCall("desktopShortcuts",null)))))
                throw new AssertionError("Desktop shortcut restart");
            try{
                shortcutHost.invoke(new MethodCall("saveDesktopShortcuts",new JSONObject().put("palette","Off").toString()));
                throw new AssertionError("Reserved palette shortcut accepted");
            }catch(IllegalArgumentException expected){/* Preserve existing bindings. */}
            if(!shortcutBindings.similar(new JSONObject((String)shortcutHost.invoke(new MethodCall("desktopShortcuts",null)))))
                throw new AssertionError("Invalid shortcut replaced preferences");
        }finally{shortcutHost.worker.shutdownNow();}
        // History is local UI state, read again by a newly created host.
        var recent=new JSONArray(List.of("open","section-Looks","copy"));
        if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("saveDesktopRecentCommands",recent.toString()))))
            throw new AssertionError("Recent command save");
        var reopened=new DesktopHost(home);
        try{
            if(!recent.similar(new JSONArray((String)reopened.invoke(new MethodCall("desktopRecentCommands",null)))))
                throw new AssertionError("Recent command restart");
            for(String invalid:List.of("[\"open\",\"open\"]","[\"palette\"]","[42]","[\"a\",\"b\",\"c\",\"d\",\"e\",\"f\",\"g\",\"h\",\"i\"]")){
                try{
                    reopened.invoke(new MethodCall("saveDesktopRecentCommands",invalid));
                    throw new AssertionError("Invalid recent commands accepted");
                }catch(IllegalArgumentException expected){/* Preserve last valid history. */}
            }
            if(!recent.similar(new JSONArray((String)reopened.invoke(new MethodCall("desktopRecentCommands",null)))))
                throw new AssertionError("Invalid history replaced preferences");
            var archive=new ByteArrayOutputStream();
            new WorkspaceArchive(home,home,cache,studio.prefs()).save(archive);
            try(var zip=new java.util.zip.ZipInputStream(new ByteArrayInputStream(archive.toByteArray()))){
                for(var entry=zip.getNextEntry();entry!=null;entry=zip.getNextEntry())
                    if((entry.getName().contains("desktop-recent-commands")||entry.getName().contains("desktop-shortcuts")||entry.getName().contains("desktop-favourite-commands")||entry.getName().contains("desktop-toolbar")||entry.getName().contains("desktop-cpu-limit")))throw new AssertionError("Local history in archive");
            }
        }finally{reopened.worker.shutdownNow();}
        var slice=new JSONObject((String)studio.invoke(new MethodCall("desktopLutSlice",Map.of("id",0,"axis",2,"level",127))));
        if(slice.getJSONArray("targets").length()!=81||slice.getJSONArray("targets").getInt(0)!=127||
            slice.getJSONArray("targets").getInt(80)!=0xffff7f||slice.getBoolean("coordinates"))
            throw new AssertionError("LUT identity slice");
        try{
            studio.invoke(new MethodCall("desktopApplyMeasuredInks",new int[6]));
            throw new AssertionError("Invalid measurement accepted");
        }catch(IllegalArgumentException expected){/* Preserve calibration. */}
        studio.invoke(new MethodCall("desktopApplyMeasuredInks",Arrays.copyOf(Studio.PAPER,6)));
        if(!studio.prefs().getBoolean("measured",false))throw new AssertionError("Manual calibration not installed");
        studio.invoke(new MethodCall("apply",false));
        // Explorer document launches use these same bounded native readers.
        File lookFile=new File(home,"look-é-写真.orlook");
        String lookDocument="{\"format\":\"orlook-1\",\"name\":\"Fjell 写真\"}";
        write(lookFile,lookDocument.getBytes(StandardCharsets.UTF_8));
        if(!lookDocument.equals(studio.invoke(new MethodCall("importLook",null,List.of(lookFile.getAbsolutePath())))))
            throw new AssertionError("Selected look bytes");
        write(lookFile,new byte[32769]);
        try{
            studio.invoke(new MethodCall("importLook",null,List.of(lookFile.getAbsolutePath())));
            throw new AssertionError("Oversize look accepted");
        }catch(IllegalArgumentException expected){/* Bounded read. */}
        Files.delete(lookFile.toPath());
        File lutFile=new File(home,"table-é-写真.orlut");
        byte[] lutBytes=CameraLut.encode(Arrays.copyOf(Studio.PAPER,6));
        write(lutFile,lutBytes);
        if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("importPlus",null,List.of(lutFile.getAbsolutePath())))))
            throw new AssertionError("Selected LUT import");
        write(lutFile,Arrays.copyOf(lutBytes,lutBytes.length-1));
        try{
            studio.invoke(new MethodCall("importPlus",null,List.of(lutFile.getAbsolutePath())));
            throw new AssertionError("Invalid LUT accepted");
        }catch(IOException expected){/* Keep the approved private LUT. */}
        if(!Arrays.equals(lutBytes,Files.readAllBytes(new File(home,PlusPack.NAME).toPath())))
            throw new AssertionError("Failed LUT import changed installed bytes");
        studio.invoke(new MethodCall("removePlus",null));
        Files.delete(lutFile.toPath());
        Map<?,?> catalog=(Map<?,?>)studio.catalogue();
        List<?> profiles=(List<?>)catalog.get("Profile");
        if(!profiles.contains("Skipper Vivid")||!"Skipper".equals(((List<?>)catalog.get("Color")).get(40)))throw new AssertionError("Catalogue");
        int[] p=new int[160*120];
        for(int y=0;y<120;y++)for(int x=0;x<160;x++)p[y*160+x]=0xff000000|(x*255/159)<<16|(y*255/119)<<8|((x+y)*255/278);
        var fixture=Bitmap.createBitmap(p,160,120,Bitmap.Config.ARGB_8888);
        Bitmap oriented=JpegOrientation.apply(fixture,6);
        int[] corner=new int[1];oriented.getPixels(corner,0,1,119,0,1,1);
        if(oriented.getWidth()!=120||oriented.getHeight()!=160||corner[0]!=p[0])throw new AssertionError("EXIF rotation");
        var input=new File(home,"photo-é-写真.png");write(input,bitmapPng(fixture));
        if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("pick",null,List.of(input.getAbsolutePath()))))||studio.currentSource()==null)
            throw new AssertionError("Selected photo import");
        if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("pickClipboard",bitmapPng(fixture))))||
            studio.currentSource().getWidth()!=160||studio.currentSource().getHeight()!=120)
            throw new AssertionError("Clipboard photo import");
        Bitmap imported=studio.currentSource();
        try{
            studio.invoke(new MethodCall("pickClipboard",new byte[]{1,2,3}));
            throw new AssertionError("Invalid clipboard photo accepted");
        }catch(IOException expected){/* Preserve existing source. */}
        if(studio.currentSource()!=imported)throw new AssertionError("Failed clipboard import changed source");
        try{
            studio.invoke(new MethodCall("pick",null));
            throw new AssertionError("Missing picker paths did not fail");
        }catch(IOException expected){/* A headless worker must not open another dialog. */}
        try{
            studio.invoke(new MethodCall("pick",null,List.of(new File(home,"missing.png").getAbsolutePath())));
            throw new AssertionError("Missing photo was imported");
        }catch(IOException expected){/* Existing photo must survive failed import. */}
        if(studio.currentSource()!=imported)throw new AssertionError("Failed import changed existing source");
        Map<String,Object> recipe=new HashMap<>();
        for(String key:new String[]{"Profile","Dither","Texture","Filter","light","distanceSim","rotation","flip","fill","x","y","paper","Brightness","Sharpness","Clarity","Border","Exposure","S-curve","Lab range","Text protection","PC-98"})recipe.put(key,0);
        for(String key:Colour.bands)recipe.put(key,0);
        recipe.put("Profile",profiles.indexOf("Skipper Refined"));recipe.put("Color",42);recipe.put("zoom",1);recipe.put("Saturation",105);recipe.put("Contrast",102);recipe.put("Strength",100);
        recipe.put("Texture mix",55);recipe.put("Pattern size",16);recipe.put("Lanczos3",1);recipe.put("Edges",-1);recipe.put("Pixel size",4);
        // Exercise the exact geometry used by comparison, including the mat.
        recipe.put("rotation",90);recipe.put("flip",1);recipe.put("fill",1);
        recipe.put("x",-30);recipe.put("y",20);recipe.put("zoom",1.2);recipe.put("Border",10);
        Map<?,?> rendered=(Map<?,?>)studio.invoke(new MethodCall("render",recipe));
        if(rendered==null||((byte[])rendered.get("bytes")).length<100||studio.approvedPixels().length!=Studio.SIZE)throw new AssertionError("Rendered preview");
        byte[] raw=studio.approvedPixels().clone();
        // Force a fresh native render at each limit, not a cache hit. Keep
        // this same source/recipe and compare the actual approved wire bytes.
        // Log timings for this desktop CI JVM as diagnostics, not thresholds.
        String recoveryId="1234567890123456";
        studio.invoke(new MethodCall("checkpointImport",Map.of("epoch",studio.currentEpoch(),"id",recoveryId)));
        studio.invoke(new MethodCall("recoverImport",recoveryId));
        if(studio.currentSource().getWidth()!=160||studio.currentSource().getHeight()!=120)throw new AssertionError("Import recovery");
        Files.deleteIfExists(studio.importCheckpoint(recoveryId).toPath());
        for(int cpu:new int[]{1,2,4,0}){
            studio.invoke(new MethodCall("saveDesktopCpuBudget",cpu));
            studio.invoke(new MethodCall("pickClipboard",bitmapPng(fixture)));
            long started=System.nanoTime();
            rendered=(Map<?,?>)studio.invoke(new MethodCall("render",recipe));
            long milliseconds=(System.nanoTime()-started)/1000000;
            if(rendered==null||!Arrays.equals(raw,studio.approvedPixels()))
                throw new AssertionError("CPU cap changed approved packed raster");
            System.out.println("Desktop CPU proof cap "+studio.cpuEffective()+" (requested "+cpu+"): "+milliseconds+" ms; exact packed parity");
        }
        int[] counts=(int[])studio.invoke(new MethodCall("desktopPigmentCounts",null));
        int[] referenceCounts=new int[6];
        for(int colour:Studio.preview(raw,Photo.palette))
            for(int i=0;i<Photo.palette.length;i++)if(colour==Photo.palette[i])referenceCounts[i]++;
        if(!Arrays.equals(counts,referenceCounts)||Arrays.stream(counts).sum()!=Photo.W*Photo.H||
            !Arrays.equals(studio.approvedPixels(),raw))throw new AssertionError("Approved pigment counts");
        byte[] known=new byte[Studio.SIZE];
        for(int i=0;i<known.length;i++)known[i]=(byte)(i%3==0?0x01:i%3==1?0x23:0x56);
        for(int n:proofPigmentCounts(known))if(n!=320000)throw new AssertionError("Wire nibble order");
        byte[] indices=proofPigmentIndices(known);
        for(int i=0;i<indices.length;i++)if(indices[i]!=i%6)throw new AssertionError("Pigment index order");
        byte[] inspected=(byte[])studio.invoke(new MethodCall("desktopPigmentIndices",null));
        int[] inspectedCounts=new int[6];
        for(byte index:inspected)inspectedCounts[index]++;
        if(!Arrays.equals(inspectedCounts,counts)||!Arrays.equals(studio.approvedPixels(),raw))
            throw new AssertionError("Approved pigment visibility snapshot");
        inspected[0]=(byte)((inspected[0]+1)%6);
        if(!Arrays.equals(studio.approvedPixels(),raw))throw new AssertionError("Pigment indices alias approved raster");
        known[0]=(byte)0x04;
        try{proofPigmentIndices(known);throw new AssertionError("Unknown pigment index accepted");}
        catch(IllegalStateException expected){/* reject unknown wire symbols */}
        try{proofPigmentCounts(known);throw new AssertionError("Unknown pigment accepted");}
        catch(IllegalStateException expected){/* reject unknown wire symbols */}

        // Crop inspection must be a full-size pre-adjustment proof and
        // must not mutate either the approved pigment raster or resize cache.
        int[] geometry=studio.geometry().clone();
        for(String operation:List.of("desktopAdjustedCrop","desktopOutputProof")){
            byte[] proof=(byte[])studio.invoke(new MethodCall(operation,null));
            Bitmap check=BitmapFactory.decodeByteArray(proof,0,proof.length);
            if(check==null||check.getWidth()!=Photo.W||check.getHeight()!=Photo.H)
                throw new AssertionError(operation+" dimensions");
            check.recycle();
        }
        byte[] originalPng=(byte[])studio.invoke(new MethodCall("desktopOriginalCrop",null));
        Bitmap originalCrop=BitmapFactory.decodeByteArray(originalPng,0,originalPng.length);
        if(originalCrop==null||originalCrop.getWidth()!=Photo.W||originalCrop.getHeight()!=Photo.H)
            throw new AssertionError("Original comparison dimensions");
        int[] originalPixels=new int[Photo.W*Photo.H];
        originalCrop.getPixels(originalPixels,0,Photo.W,0,0,Photo.W,Photo.H);
        for(int y=0;y<Photo.H;y++)for(int x=0;x<Photo.W;x++){
            int i=y*Photo.W+x;
            boolean mat=x<20||x>=Photo.W-20||y<20||y>=Photo.H-20;
            if(originalPixels[i]!=(mat?Color.WHITE:geometry[i]))
                throw new AssertionError("Original comparison crop parity");
        }
        if(!Arrays.equals(studio.geometry(),geometry)||!Arrays.equals(studio.approvedPixels(),raw))
            throw new AssertionError("Original comparison mutated approved pixels");
        originalCrop.recycle();
        var dest=new File(home,"export-é-写真.png");
        if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("export",false,List.of(dest.getAbsolutePath())))))
            throw new AssertionError("Selected file export");
        Bitmap output=BitmapFactory.decodeFile(dest.getPath());
        if(output==null||output.getWidth()!=1200||output.getHeight()!=1600)throw new AssertionError("Export dimensions");
        int[] actual=new int[Photo.W*Photo.H];output.getPixels(actual,0,Photo.W,0,0,Photo.W,Photo.H);
        if(!Arrays.equals(actual,Studio.preview(raw,Photo.palette)))throw new AssertionError("Export pixel parity");
        if(!Arrays.equals((byte[])studio.invoke(new MethodCall("copyImage",null)),Files.readAllBytes(dest.toPath())))
            throw new AssertionError("Clipboard PNG parity");
        if(studio.libraryStore().list(false).length!=1)throw new AssertionError("Export history");
        // A queued batch entry must use the existing batch renderer, with
        // unique outputs and no change to the editor's approved raster.
        Map<String,Object> batchRecipe=new HashMap<>(recipe);
        batchRecipe.put("rotation",0);batchRecipe.put("flip",0);batchRecipe.put("zoom",1);
        batchRecipe.put("x",0);batchRecipe.put("y",0);
        File zip=new File(home,"queue-parity.zip");
        studio.invoke(new MethodCall("batchZip",batchRecipe,List.of(input.getAbsolutePath(),zip.getAbsolutePath())));
        Map<String,Object> batchArguments=Map.of("batchRecipe",batchRecipe,"batchRequestId","smoke-request");
        String queued=(String)studio.invoke(new MethodCall("renderBatchItem",batchArguments,List.of(input.getAbsolutePath(),home.getAbsolutePath())));
        String another=(String)studio.invoke(new MethodCall("renderBatchItem",batchRecipe,List.of(input.getAbsolutePath(),home.getAbsolutePath())));
        try(var archive=new java.util.zip.ZipFile(zip)){
            byte[] expected=archive.getInputStream(archive.getEntry("Photo-001.png")).readAllBytes();
            if(queued.equals(another)||!Arrays.equals(expected,Files.readAllBytes(Path.of(queued)))||
                !Arrays.equals(expected,Files.readAllBytes(Path.of(another)))||!Arrays.equals(raw,studio.approvedPixels()))
                throw new AssertionError("Batch item parity or collision handling");
        }
        // A caller-supplied output stem cannot traverse directories or
        // overwrite a pre-existing file or the source, and keeps exact pixels.
        var namedArguments=new HashMap<>(batchArguments);
        byte[] inputBefore=Files.readAllBytes(input.toPath());
        File collisionName=new File(home,"queued-custom.png");
        write(collisionName,new byte[]{42});
        namedArguments.put("batchStem","queued-custom");
        String named=(String)studio.invoke(new MethodCall("renderBatchItem",namedArguments,List.of(input.getAbsolutePath(),home.getAbsolutePath())));
        if(!named.endsWith("queued-custom-2.png")||
            !Arrays.equals(Files.readAllBytes(collisionName.toPath()),new byte[]{42})||
            !Arrays.equals(inputBefore,Files.readAllBytes(input.toPath()))||
            !Arrays.equals(Files.readAllBytes(Path.of(queued)),Files.readAllBytes(Path.of(named)))||
            !Arrays.equals(raw,studio.approvedPixels()))throw new AssertionError("Named batch output parity or collision");
        for(String invalid:List.of("../unsafe","CON","trailing ","folder/name")){
            namedArguments.put("batchStem",invalid);
            try{
                studio.invoke(new MethodCall("renderBatchItem",namedArguments,List.of(input.getAbsolutePath(),home.getAbsolutePath())));
                throw new AssertionError("Unsafe batch output name accepted");
            }catch(IllegalArgumentException expected){/* Reject before rendering. */}
        }
        // A cancellation inside the exact renderer must not reserve or
        // publish an output, mutate the editor, or poison subsequent renders.
        Path cancelledFolder=Files.createTempDirectory(home.toPath(),"cancelled-batch-");
        var checkpoints=new java.util.concurrent.atomic.AtomicInteger();
        FrameTools.superseded.set(()->checkpoints.incrementAndGet()>2);
        try{
            studio.invoke(new MethodCall("renderBatchItem",batchArguments,List.of(input.getAbsolutePath(),cancelledFolder.toString())));
            throw new AssertionError("Cancelled batch item completed");
        }catch(CancellationException expected){/* No file committed. */}
        finally{FrameTools.superseded.remove();}
        try(var files=Files.list(cancelledFolder)){
            if(files.findAny().isPresent()||!Arrays.equals(raw,studio.approvedPixels()))
                throw new AssertionError("Cancelled batch wrote output or mutated editor");
        }
        Files.delete(cancelledFolder);
        String testQueue=new JSONObject().put("version",1).put("jobs",new JSONArray().put(new JSONObject().put("state","Queued"))).toString();
        studio.invoke(new MethodCall("saveDesktopBatchQueue",testQueue));
        studio.invoke(new MethodCall("desktopBatchProgressSave",Map.of("index",0,"state","Rendering","output","","error","")));
        if(!new JSONObject((String)studio.invoke(new MethodCall("desktopBatchQueue",null))).getJSONArray("jobs").getJSONObject(0).getString("state").equals("Rendering"))
            throw new AssertionError("Batch checkpoint recovery");
        String queue=new JSONObject().put("version",1).put("jobs",new JSONArray()).toString();
        if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("saveDesktopBatchQueue",queue)))||
            !new JSONObject(queue).similar(new JSONObject((String)studio.invoke(new MethodCall("desktopBatchQueue",null)))))
            throw new AssertionError("Batch queue persistence");
        // Non-ASCII path bytes can exceed the durable queue limit even
        // when the JSON character count is well below it. An oversized
        // existing queue is not an empty queue and must never be discarded.
        Path queuePath=home.toPath().resolve("desktop-batch-queue.json");
        byte[] savedQueue=Files.readAllBytes(queuePath);
        var longPaths=new JSONArray();
        String longPhoto="C:/Photos/"+"漢".repeat(10000)+".png";
        for(int i=0;i<150;i++)longPaths.put(new JSONObject().put("source",longPhoto)
            .put("folder","C:/Output").put("catalog","test").put("recipe",new JSONObject().put("Profile",1))
            .put("state","Queued").put("output","").put("error",""));
        String largeQueue=new JSONObject().put("version",1).put("jobs",longPaths).toString();
        byte[] largeBytes=largeQueue.getBytes(StandardCharsets.UTF_8);
        if(largeQueue.length()>=4194304||largeBytes.length<=4194304)
            throw new AssertionError("Invalid oversized queue fixture");
        boolean readRejected=false,writeRejected=false,preserved=false;
        try{
            Files.write(queuePath,largeBytes);
            try{studio.invoke(new MethodCall("desktopBatchQueue",null));}
            catch(IOException expected){readRejected=true;}
            preserved=Arrays.equals(largeBytes,Files.readAllBytes(queuePath));
            Files.write(queuePath,savedQueue);
            try{studio.invoke(new MethodCall("saveDesktopBatchQueue",largeQueue));}
            catch(IllegalArgumentException expected){writeRejected=true;}
            preserved&=Arrays.equals(savedQueue,Files.readAllBytes(queuePath));
        }finally{Files.write(queuePath,savedQueue);}
        if(!readRejected||!writeRejected||!preserved)
            throw new AssertionError("Batch queue byte limit or preservation: read="+readRejected+
                ", write="+writeRejected+", preserved="+preserved);
        try{
            Files.delete(queuePath);
            if(studio.invoke(new MethodCall("desktopBatchQueue",null))!=null)
                throw new AssertionError("Absent batch queue is not new");
            Files.createDirectory(queuePath);
            try{
                studio.invoke(new MethodCall("desktopBatchQueue",null));
                throw new AssertionError("Non-file batch queue treated as empty");
            }catch(IOException expected){/* The workspace must remain locked. */}
        }finally{
            if(Files.isDirectory(queuePath))Files.delete(queuePath);
            Files.write(queuePath,savedQueue);
        }
        System.out.println("Windows batch queue: oversized UTF-8 read/write rejected; previous queue retained");

        boolean keep=studio.prefs().getBoolean("keep",true);
        studio.prefs().edit().putBoolean("keep",false).apply();
        try{
            String name="unique.png";
            File collision=new File(home,name);write(collision,new byte[]{42});
            String unique=(String)studio.invoke(new MethodCall("exportUnique",name,List.of(home.getAbsolutePath())));
            if(!unique.endsWith("unique-2.png")||!Arrays.equals(Files.readAllBytes(collision.toPath()),new byte[]{42})||
                !Arrays.equals(Files.readAllBytes(Path.of(unique)),Files.readAllBytes(dest.toPath())))
                throw new AssertionError("Collision-safe direct export");
        }finally{studio.prefs().edit().putBoolean("keep",keep).apply();}
        var filePrefs=new JSONObject().put("folder",home.getAbsolutePath()).put("template","OpenReflection-[date]-[time]");
        if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("saveDesktopFiles",filePrefs.toString())))||
            !filePrefs.similar(new JSONObject((String)studio.invoke(new MethodCall("desktopFiles",null)))))
            throw new AssertionError("Desktop file preferences round trip");
        try{
            studio.invoke(new MethodCall("saveDesktopFiles",filePrefs.put("template","../unsafe").toString()));
            throw new AssertionError("Unsafe export template accepted");
        }catch(IllegalArgumentException expected){/* Leave settings intact. */}
        Map<String,Object> score=new HashMap<>(recipe);
        score.put("previewWidth",150);score.put("autoMetrics",true);
        if(!(studio.invoke(new MethodCall("scorePreview",score)) instanceof List))throw new AssertionError("Auto score");
        var state=new JSONObject().put("edit",new JSONObject(recipe)).toString();
        var id="1234567890123456";
        if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("saveProject",Map.of("id",id,"epoch",studio.currentEpoch(),"state",state,"thumb",rendered.get("thumb"))))))throw new AssertionError("Save project");
        studio.invoke(new MethodCall("openProject",id));
        rendered=(Map<?,?>)studio.invoke(new MethodCall("render",recipe));
        if(rendered==null||!Arrays.equals(studio.approvedPixels(),raw))throw new AssertionError("Reopen parity");
        studio.invoke(new MethodCall("star",false));if(studio.libraryStore().list(true).length!=1)throw new AssertionError("Favourite");
        // A damaged metadata sidecar must not hide the entire Library.
        File favoriteFile=studio.libraryStore().list(true)[0], sidecar=LibraryStore.meta(favoriteFile);
        byte[] originalMetadata=Files.readAllBytes(sidecar.toPath());
        byte[] damagedMetadata="{broken metadata".getBytes(java.nio.charset.StandardCharsets.UTF_8);
        try{
            Files.write(sidecar.toPath(),damagedMetadata);
            JSONObject recentGroups=new JSONObject((String)studio.invoke(new MethodCall("homeGroups",0)));
            JSONArray favorites=new JSONObject((String)studio.invoke(new MethodCall("homeGroups",1))).getJSONArray("photos");
            if(recentGroups.getJSONArray("photos").length()!=0||!recentGroups.has("originals")||
               favorites.length()!=1||!favoriteFile.getName().equals(favorites.getJSONObject(0).getString("id"))||
               !Arrays.equals(damagedMetadata,Files.readAllBytes(sidecar.toPath())))
                throw new AssertionError("Home grouping must isolate shelves and preserve damaged metadata");
            JSONArray photos=new JSONObject((String)studio.invoke(new MethodCall("libraryIndex",null))).getJSONArray("photos");
            boolean favoriteVisible=false,sentVisible=false;
            for(int i=0;i<photos.length();i++){
                JSONObject row=photos.getJSONObject(i);
                if(row.getString("kind").equals("favorite")&&row.getString("id").equals(favoriteFile.getName())){
                    favoriteVisible=true;
                    if(row.getLong("size")!=favoriteFile.length()||row.getLong("date")!=favoriteFile.lastModified())
                        throw new AssertionError("Invalid fallback metadata");
                }
                if(row.getString("kind").equals("sent"))sentVisible=true;
            }
            if(!favoriteVisible||!sentVisible||
                !Arrays.equals(damagedMetadata,Files.readAllBytes(sidecar.toPath())))
                throw new AssertionError("Damaged sidecar hid Library images or was overwritten");
        }finally{Files.write(sidecar.toPath(),originalMetadata);}
        byte[] originalPreview=(byte[])studio.invoke(new MethodCall("homeOriginal",id));
        Bitmap previewCheck=BitmapFactory.decodeByteArray(originalPreview,0,originalPreview.length);
        if(previewCheck==null||Math.max(previewCheck.getWidth(),previewCheck.getHeight())>640)
            throw new AssertionError("Invalid Home source preview");
        verifyDesktopThumbnailAdmission(id);
        for(boolean enabled:new boolean[]{true,false}){
            if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("saveDesktopNotifications",enabled)))||
                !Boolean.valueOf(enabled).equals(studio.invoke(new MethodCall("desktopNotifications",null))))
                throw new AssertionError("Desktop notification preference round trip");
        }
        try{
            studio.invoke(new MethodCall("saveDesktopNotifications","true"));
            throw new AssertionError("Non-boolean notification preference accepted");
        }catch(IllegalArgumentException expected){/* Preserve last valid value. */}
        if(!Boolean.FALSE.equals(studio.invoke(new MethodCall("desktopNotifications",null))))
            throw new AssertionError("Invalid notification preference changed opt-out");
        classificationSelfTest(id);
        DesktopSmartCollections.selfTest(home);
        workspaceMigrationSelfTest(id,state);
        collageSourceSelfTest();
        System.out.println("Windows backend smoke: catalogue, decode, render, exact PNG, Auto, projects, favourites, workspace migration and collage replacement passed");
    }
    // Hold the thumbnail worker and prove that editor requests still complete.
    private void verifyDesktopThumbnailAdmission(String project)throws Exception{
        String favorite=studio.libraryStore().list(true)[0].getName();
        Map<String,Object> saved=Map.of("name",favorite,"stars",true);
        byte[] sourcePng=(byte[])studio.invoke(new MethodCall("desktopThumbnailSource",Map.of("source",project,"edge",128)));
        byte[] proofPng=(byte[])studio.invoke(new MethodCall("desktopThumbnailSource",saved));
        var recovered=BitmapFactory.decodeByteArray(sourcePng,0,sourcePng.length);
        if(recovered==null||Math.max(recovered.getWidth(),recovered.getHeight())>128||
                BitmapFactory.decodeByteArray(proofPng,0,proofPng.length)==null)
            throw new AssertionError("Desktop thumbnail recovery");
        byte[] projectPng=(byte[])studio.invoke(new MethodCall("projectThumb",project));
        byte[] savedPng=(byte[])studio.invoke(new MethodCall("thumb",saved));
        if(projectPng==null||savedPng==null||projectPng.length==0||savedPng.length==0)
            throw new AssertionError("Thumbnail fixture unavailable");
        for(boolean ink:new boolean[]{false,true}){
            studio.invoke(new MethodCall("setting",Map.of("key","libraryInkPreview","value",ink)));
            Map<?,?> settings=(Map<?,?>)studio.invoke(new MethodCall("settings",null));
            byte[] thumbnail=(byte[])studio.invoke(new MethodCall("thumb",saved));
            if(!Boolean.valueOf(ink).equals(settings.get("libraryInkPreview"))||
                    Arrays.equals(savedPng,thumbnail)!=ink)
                throw new AssertionError("Saved thumbnail palette did not follow the Library setting");
        }
        int count=12;
        var ready=new CountDownLatch(1);var release=new CountDownLatch(1);var replies=new CountDownLatch(count+1);
        var bytes=new ByteArrayOutputStream();PrintStream original=System.out;
        studio.thumbnails.execute(()->{
            ready.countDown();
            try{if(!release.await(15,TimeUnit.SECONDS))throw new AssertionError("Thumbnail gate timeout");}
            catch(InterruptedException e){Thread.currentThread().interrupt();}
        });
        try(var capture=new PrintStream(new OutputStream(){
            @Override public void write(int b){bytes.write(b);if(b=='\n')replies.countDown();}
            @Override public void write(byte[] b,int off,int len){bytes.write(b,off,len);for(int i=off;i<off+len;i++)if(b[i]=='\n')replies.countDown();}
        },true,StandardCharsets.UTF_8)){
            if(!ready.await(15,TimeUnit.SECONDS))throw new AssertionError("Worker did not reach gate");
            System.setOut(capture);
            for(int i=0;i<count;i++)studio.accept(new JSONObject().put("id",100+i)
                .put("method",i%2==0?"projectThumb":"thumb").put("args",i%2==0?project:new JSONObject(saved)));
            studio.accept(new JSONObject().put("id",999).put("method","settings"));
            studio.worker.submit(()->{}).get(10,TimeUnit.SECONDS);
            if(replies.getCount()!=count)throw new AssertionError("Editor blocked by thumbnails");
            release.countDown();
            if(!replies.await(30,TimeUnit.SECONDS))throw new AssertionError("Missing thumbnail replies");
            studio.worker.submit(()->{}).get(10,TimeUnit.SECONDS);
        }finally{release.countDown();System.setOut(original);}
        List<String> lines=bytes.toString(StandardCharsets.UTF_8).lines().toList();
        if(lines.size()!=count+1)throw new AssertionError("Unexpected thumbnail replies");
        int interactive=-1,next=100;
        for(int i=0;i<lines.size();i++){
            JSONObject row=new JSONObject(lines.get(i));int id=row.getInt("id");
            if(row.has("error"))throw new AssertionError("Thumbnail batch error");
            if(id==999){interactive=i;continue;}
            if(id!=next++)throw new AssertionError("Thumbnail ordering changed");
            byte[] png=Base64.getDecoder().decode(row.getJSONObject("result").getString("__or_bytes"));
            if(!Arrays.equals(png,id%2==0?projectPng:savedPng))throw new AssertionError("Thumbnail bytes changed");
        }
        if(interactive!=0)throw new AssertionError("Interactive request waited behind "+interactive+" thumbnails instead of zero");
        if(next!=100+count)throw new AssertionError("Missing thumbnail completions");
        System.out.println("Desktop thumbnail admission: interactive request waited behind "+interactive+" of "+count+" thumbnails; PNG parity passed");
    }
    private void classificationSelfTest(String id)throws Exception{
        String project="project/"+id,favorite="favorite/"+studio.libraryStore().list(true)[0].getName();
        String before=studio.libraryStore().tags().toString();
        JSONObject request=new JSONObject().put("ids",new JSONArray(List.of(project))).put("rating",5);
        studio.invoke(new MethodCall("saveDesktopLibraryClassification",request.toString()));
        request=new JSONObject().put("ids",new JSONArray(List.of(project,favorite))).put("label","blue");
        studio.invoke(new MethodCall("saveDesktopLibraryClassification",request.toString()));
        // Re-read the atomic file with a fresh worker object; separate
        // Library identities do not inherit each other's ratings.
        var reopened=new DesktopHost(home);
        try{
            JSONObject data=new JSONObject((String)reopened.invoke(new MethodCall("desktopLibraryClassification",null)));
            if(data.getJSONObject(project).getInt("rating")!=5||
                data.getJSONObject(favorite).getInt("rating")!=0||
                !"blue".equals(data.getJSONObject(favorite).getString("label")))
                throw new AssertionError("Library classification round trip");
        }finally{reopened.worker.shutdownNow();}
        String saved=(String)studio.invoke(new MethodCall("desktopLibraryClassification",null));
        try{
            request=new JSONObject().put("ids",new JSONArray(List.of(project,"project/999999999999"))).put("rating",2);
            studio.invoke(new MethodCall("saveDesktopLibraryClassification",request.toString()));
            throw new AssertionError("Invalid library identity accepted");
        }catch(IllegalArgumentException expected){/* All or nothing. */}
        if(!saved.equals(studio.invoke(new MethodCall("desktopLibraryClassification",null))))
            throw new AssertionError("Classification transaction partially applied");
        request=new JSONObject().put("ids",new JSONArray(List.of(project))).put("rating",0);
        studio.invoke(new MethodCall("saveDesktopLibraryClassification",request.toString()));
        request=new JSONObject().put("ids",new JSONArray(List.of(favorite))).put("label","");
        JSONObject cleared=new JSONObject((String)studio.invoke(new MethodCall("saveDesktopLibraryClassification",request.toString())));
        if(cleared.has(favorite)||cleared.getJSONObject(project).getInt("rating")!=0||
            !"blue".equals(cleared.getJSONObject(project).getString("label"))||
            !before.equals(studio.libraryStore().tags().toString())||studio.libraryStore().list(true).length!=1)
            throw new AssertionError("Classification changed library data");
    }

    private int collageId(Object row){return ((Number)((Map<?,?>)row).get("id")).intValue();}
    private byte[] collageCropSelfTest(int id)throws Exception{
        return (byte[])studio.invoke(new MethodCall("collageCrop",Map.of(
            "id",id,"left",0.125,"top",0.25,"right",0.875,"bottom",0.75)));
    }
    private void collageSourceSelfTest()throws Exception{
        // Local scratch PNG inputs; no file chooser or user photo is needed.
        File[] files=new File[3];
        for(int i=0;i<files.length;i++){
            int[] pixels=new int[80*120];Arrays.fill(pixels,Photo.palette[i+1]);
            files[i]=new File(home,"collage-fixture-"+i+".png");
            write(files[i],bitmapPng(Bitmap.createBitmap(pixels,80,120,Bitmap.Config.ARGB_8888)));
        }
        List<Object> first=studio.collagePhotos(new File[]{files[0],files[1]},true);
        int a=collageId(first.get(0)),b=collageId(first.get(1));
        studio.invoke(new MethodCall("collageKeep",List.of(a,b)));
        byte[] cropA=collageCropSelfTest(a),cropB=collageCropSelfTest(b);
        byte[] smaller=(byte[])studio.invoke(new MethodCall("collageCrop",Map.of(
            "id",a,"scale",0.25,"left",0.0,"top",0.0,"right",1.0,"bottom",1.0)));
        Bitmap scaled=BitmapFactory.decodeByteArray(smaller,0,smaller.length);
        if(scaled.getWidth()!=23||scaled.getHeight()!=35)throw new AssertionError("Scaled crop");
        if(Arrays.equals(cropA,cropB))throw new AssertionError("Distinct collage fixtures");
        if(studio.collagePhotos(null,false)!=null||studio.collagePhotos(new File[0],true)!=null||
            !studio.photoIds().equals(Set.of(a,b)))throw new AssertionError("Cancelled collage selection");
        try{
            studio.collagePhotos(new File[]{files[0],files[1]},false);
            throw new AssertionError("Single replacement accepted multiple inputs");
        }catch(IllegalArgumentException expected){
            if(!"Choose one photo".equals(expected.getMessage()))throw expected;
        }
        try{
            studio.collagePhotos(new File[]{files[2],new File(home,"collage-missing.png")},true);
            throw new AssertionError("Invalid collage batch was accepted");
        }catch(IOException expected){/* No partially prepared ID may survive. */}
        if(!studio.photoIds().equals(Set.of(a,b))||
            !Arrays.equals(cropA,collageCropSelfTest(a))||
            !Arrays.equals(cropB,collageCropSelfTest(b)))throw new AssertionError("Failed selection changed the existing collage");
        int replacement=collageId(studio.collagePhotos(new File[]{files[2]},false).get(0));
        if(!studio.photoIds().equals(Set.of(a,b,replacement))||
            !Arrays.equals(cropB,collageCropSelfTest(b)))throw new AssertionError("Replacement discarded unchanged photo");
        byte[] replaced=collageCropSelfTest(replacement);
        Bitmap cropped=BitmapFactory.decodeByteArray(replaced,0,replaced.length);
        if(cropped==null||cropped.getWidth()!=60||cropped.getHeight()!=60||
            Arrays.equals(cropB,replaced))throw new AssertionError("Replacement crop");
        studio.invoke(new MethodCall("collageKeep",List.of(b,replacement)));
        if(!studio.photoIds().equals(Set.of(b,replacement))||
            !Arrays.equals(cropB,collageCropSelfTest(b))||
            !Arrays.equals(replaced,collageCropSelfTest(replacement)))throw new AssertionError("Collage prune lost active source");
        // Adding one more photo is valid in the multiple-selection mode.
        int added=collageId(studio.collagePhotos(new File[]{files[0]},true).get(0));
        studio.invoke(new MethodCall("collageKeep",List.of(b,replacement,added)));
        if(!studio.photoIds().equals(Set.of(b,replacement,added))||
            !Arrays.equals(cropA,collageCropSelfTest(added)))throw new AssertionError("Collage add");
        // Replace all is a normal multiple selection, then the Dart draft
        // explicitly releases all former IDs via collageKeep.
        List<Object> next=studio.collagePhotos(new File[]{files[0],files[1]},true);
        int d=collageId(next.get(0)),e=collageId(next.get(1));
        if(!studio.photoIds().containsAll(Set.of(b,replacement,added,d,e)))throw new AssertionError("Premature collage replacement");
        studio.invoke(new MethodCall("collageKeep",List.of(d,e)));
        if(!studio.photoIds().equals(Set.of(d,e))||
            !Arrays.equals(cropA,collageCropSelfTest(d))||
            !Arrays.equals(cropB,collageCropSelfTest(e)))throw new AssertionError("Replace-all crop parity");
        studio.invoke(new MethodCall("collageKeep",List.of()));
        if(!studio.photoIds().isEmpty())throw new AssertionError("Collage release");
    }
    // Use the shared application archive writer, not a hand-built ZIP,
    // with a real saved project and explicit source paper choices.
    private void workspaceMigrationSelfTest(String id,String state)throws Exception{
        List<String> groups=List.of("settings","projects","favourites","sent","lut");
        for(String model:List.of("ringlet","other")){
            if(!Boolean.TRUE.equals(studio.invoke(new MethodCall("setHardware",model))))throw new AssertionError("Source paper selection");
            var bytes=new ByteArrayOutputStream();
            new WorkspaceArchive(home,home,cache,studio.prefs()).save(bytes);
            byte[] archive=bytes.toByteArray();
            var fresh=new DesktopHost(new File(home,"migration-"+model));
            boolean initiallyStored;
            try{
                Map<?,?> settings=(Map<?,?>)fresh.invoke(new MethodCall("settings",null));
                if(!"skipper".equals(settings.get("hardware")))throw new AssertionError("Fresh Windows paper default");
                initiallyStored=fresh.prefs().contains("hardware");
                new WorkspaceArchive(fresh.home,fresh.home,fresh.cache,fresh.prefs()).restore(new ByteArrayInputStream(archive),groups);
                if(initiallyStored)throw new AssertionError("Unchosen desktop default was persisted");
                if(!model.equals(((Map<?,?>)fresh.invoke(new MethodCall("settings",null))).get("hardware")))throw new AssertionError("Restored paper selection");
                if(fresh.libraryStore().list(true).length!=1||fresh.libraryStore().list(false).length!=1)throw new AssertionError("Restored saved photos");
            }finally{fresh.worker.shutdownNow();}
            var restarted=new DesktopHost(fresh.home);
            try{
                if(!model.equals(((Map<?,?>)restarted.invoke(new MethodCall("settings",null))).get("hardware")))throw new AssertionError("Restored paper selection after restart");
                if(!state.equals(restarted.invoke(new MethodCall("openProject",id)))||restarted.currentSource()==null)throw new AssertionError("Restored project after restart");
            }finally{restarted.worker.shutdownNow();}
            var explicit=new DesktopHost(new File(home,"migration-explicit-"+model));
            try{
                if(!Boolean.TRUE.equals(explicit.invoke(new MethodCall("setHardware","skipper"))))throw new AssertionError("Explicit destination paper choice");
                try{
                    new WorkspaceArchive(explicit.home,explicit.home,explicit.cache,explicit.prefs()).restore(new ByteArrayInputStream(archive),groups);
                    throw new AssertionError("Explicit destination choice was overwritten");
                }catch(IOException conflict){
                    if(!conflict.getMessage().equals("Setting already exists: hardware"))throw conflict;
                }
                if(!"skipper".equals(explicit.prefs().getString("hardware",""))||new File(explicit.home,"projects/"+id+".png").exists())throw new AssertionError("Conflicting restore modified destination");
                // A user can deliberately restore just the media groups
                // without overwriting their configured paper preference.
                new WorkspaceArchive(explicit.home,explicit.home,explicit.cache,explicit.prefs()).restore(
                    new ByteArrayInputStream(archive),List.of("projects","favourites","sent"));
                if(!"skipper".equals(explicit.prefs().getString("hardware",""))||
                    !state.equals(explicit.invoke(new MethodCall("openProject",id))))throw new AssertionError("Media-only restore");
            }finally{explicit.worker.shutdownNow();}
            var collision=new DesktopHost(new File(home,"migration-collision-"+model));
            try{
                var existing=new File(collision.home,"projects/"+id+".json");
                Files.createDirectories(existing.getParentFile().toPath());
                byte[] original="existing project".getBytes(StandardCharsets.UTF_8);
                Files.write(existing.toPath(),original);
                try{
                    new WorkspaceArchive(collision.home,collision.home,collision.cache,collision.prefs()).restore(new ByteArrayInputStream(archive),groups);
                    throw new AssertionError("Existing project was overwritten");
                }catch(IOException conflict){
                    if(!conflict.getMessage().equals("Already exists: projects/"+id+".json"))throw conflict;
                }
                if(!Arrays.equals(original,Files.readAllBytes(existing.toPath()))||new File(collision.home,"projects/"+id+".png").exists()||collision.prefs().contains("hardware"))throw new AssertionError("File collision changed workspace");
            }finally{collision.worker.shutdownNow();}
        }
    }
    // Exercise the real synchronized stdout writer during the isolated
    // backend self-test, before starting any renderer requests.
    private void verifyCollageArchive()throws Exception{
        File from=Files.createTempDirectory(cache.toPath(),"archive-in").toFile();
        File to=Files.createTempDirectory(cache.toPath(),"archive-out").toFile();
        byte[] data={1,2,3};
        String key="039058c6f2c0cb492c533b0a4d14ef77cc0f78abccced5287d84a1a2011cfb81";
        Path image=from.toPath().resolve("collages/images/"+key+".png");
        Files.createDirectories(image.getParent());Files.write(image,data);
        String path="collages/123456789012/board.json";
        Path board=from.toPath().resolve(path);
        Files.createDirectories(board.getParent());
        Files.writeString(board,new JSONObject().put("version",3).put("count",2)
            .put("photos",new JSONArray().put(new JSONObject()).put(new JSONObject()))
            .put("images",new JSONArray().put(key).put(key)).toString());
        var zip=new ByteArrayOutputStream();
        var archive=new WorkspaceArchive(from,from,cache,studio.prefs());
        archive.save(zip,List.of("collages"));
        new WorkspaceArchive(to,to,cache,studio.prefs()).restore(new ByteArrayInputStream(zip.toByteArray()),List.of("collages"));
        if(!Files.exists(to.toPath().resolve(path)))throw new AssertionError("Collage restore");
        Files.delete(image);
        try{archive.save(new ByteArrayOutputStream());throw new AssertionError("Incomplete collage accepted");}
        catch(IOException expected){}
    }
    private static void verifyPreviewReplyWire(){
        byte[] png=new byte[DesktopPreviewReply.MIN_BYTES+1];new Random(151).nextBytes(png);
        var captured=new ByteArrayOutputStream();PrintStream original=System.out;
        try(var local=new PrintStream(captured,true,StandardCharsets.UTF_8)){
            System.setOut(local);
            CompletableFuture.allOf(
                CompletableFuture.runAsync(()->reply(1,Map.of("bytes",png,"width",1200,"label","雪"),null)),
                CompletableFuture.runAsync(()->reply(2,png,null)),
                CompletableFuture.runAsync(()->reply(3,null,new IOException("Synthetic error"))),
                CompletableFuture.runAsync(()->reply(4,new byte[0],null))
            ).join();
        }finally{System.setOut(original);}
        var rows=captured.toString(StandardCharsets.UTF_8).lines().toList();
        if(rows.size()!=4)throw new AssertionError("Preview reply line count");
        Set<Long> ids=new HashSet<>();
        for(String line:rows){
            JSONObject row=new JSONObject(line);long id=row.getLong("id");
            if(!ids.add(id))throw new AssertionError("Duplicate preview reply");
            if(id==3){if(!"Synthetic error".equals(row.getString("error")))throw new AssertionError("Error reply");continue;}
            JSONObject bytes=row.getJSONObject("result");
            if(id==1){if(bytes.getInt("width")!=1200||!"雪".equals(bytes.getString("label")))throw new AssertionError("Preview metadata");bytes=bytes.getJSONObject("bytes");}
            if(!Arrays.equals(id==4?new byte[0]:png,Base64.getDecoder().decode(bytes.getString("__or_bytes"))))throw new AssertionError("Preview wire bytes");
        }
        if(!ids.equals(Set.of(1L,2L,3L,4L)))throw new AssertionError("Preview reply IDs");
        captured.reset();
        try(var local=new PrintStream(captured,true,StandardCharsets.UTF_8)){
            System.setOut(local);
            reply(5,Map.of("bytes",png,"width",1200,"label","雪"),null,true);
            reply(6,Map.of("bytes",new byte[]{1,2,3}),null,true);
        }finally{System.setOut(original);}
        byte[] mixed=captured.toByteArray();int newline=0;
        while(newline<mixed.length&&mixed[newline]!=10)newline++;
        JSONObject binary=new JSONObject(new String(mixed,0,newline,StandardCharsets.UTF_8));
        if(binary.getLong("id")!=5||binary.getInt("binaryPreview")!=png.length||
            binary.getJSONObject("result").getInt("width")!=1200||
            binary.getJSONObject("result").has("bytes")||
            !Arrays.equals(png,Arrays.copyOfRange(mixed,newline+1,newline+1+png.length)))
            throw new AssertionError("Binary preview wire parity");
        JSONObject fallback=new JSONObject(new String(mixed,newline+1+png.length,
            mixed.length-newline-1-png.length,StandardCharsets.UTF_8));
        if(fallback.getLong("id")!=6||!Arrays.equals(new byte[]{1,2,3},Base64.getDecoder().decode(
            fallback.getJSONObject("result").getJSONObject("bytes").getString("__or_bytes"))))
            throw new AssertionError("Small preview legacy fallback");
    }
    // Standalone developer benchmark: actual reply encoder, no real workspace
    // or image access. Only synthetic six-ink PNGs, cached before timing.
    static void previewTransportBenchmark()throws Exception{
        List<Map<String,Object>> fixtures=new ArrayList<>();
        for(int size:new int[]{300,1200,1200}){
            int height=size*4/3;
            var image=new java.awt.image.BufferedImage(size,height,java.awt.image.BufferedImage.TYPE_INT_RGB);
            var random=new Random(151+fixtures.size());
            for(int y=0;y<height;y++)for(int x=0;x<size;x++){
                int ink=(x/20+y/50)%6;
                if(random.nextInt(3)==0||fixtures.size()==2&&random.nextBoolean())ink=random.nextInt(6);
                image.setRGB(x,y,Photo.palette[ink]);
            }
            var buffer=new ByteArrayOutputStream();
            if(!javax.imageio.ImageIO.write(image,"PNG",buffer))throw new IOException("PNG encoder unavailable");
            fixtures.add(Map.of("bytes",buffer.toByteArray(),"width",size,"height",height,"label","雪"));
        }
        var management=java.lang.management.ManagementFactory.getThreadMXBean();
        java.lang.reflect.Method allocated=null;
        try{
            Class<?> bean=Class.forName("com.sun.management.ThreadMXBean");
            if(bean.isInstance(management)&&Boolean.TRUE.equals(bean.getMethod("isThreadAllocatedMemorySupported").invoke(management))){
                bean.getMethod("setThreadAllocatedMemoryEnabled",boolean.class).invoke(management,true);
                allocated=bean.getMethod("getThreadAllocatedBytes",long.class);
            }
        }catch(ReflectiveOperationException|RuntimeException unavailable){/* Optional measurement. */}
        long thread=Thread.currentThread().getId();
        try(var reader=new BufferedReader(new InputStreamReader(System.in,StandardCharsets.UTF_8))){
            String line;while((line=reader.readLine())!=null){
                JSONObject request=new JSONObject(line);
                if(request.optBoolean("quit"))break;
                long id=request.getLong("id");
                Map<String,Object> payload=fixtures.get(request.getInt("fixture"));
                boolean binary=request.getBoolean("binary");
                long before=allocated==null?-1:(Long)allocated.invoke(management,thread);
                reply(id,payload,null,binary);
                long after=allocated==null?-1:(Long)allocated.invoke(management,thread);
                // Metadata on separate drained diagnostic pipe, never protocol.
                System.err.println("previewAllocation "+id+" "+(before<0?-1:after-before));
            }
        }
    }
}
