// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.nio.file.attribute.*;
import java.security.*;
import java.util.*;

/** Disposable Windows artwork only. Source files and workspace archives never live here. */
final class DesktopArtworkCache {
    static final List<Integer> BUDGETS=List.of(0,8,32,64,128);
    static final int DEFAULT=32;
    private static final long GIB=1L<<30, RESERVE=2*GIB;
    private static final int MAX_ENTRY=16<<20;
    private final Path root;
    private final String workspace,engine;
    private static final String ENGINE_IDENTITY=installedEngineIdentity();
    private final long[] used=new long[256];
    private final Object[] locks=new Object[256];
    private volatile long perBucket,epoch;
    private volatile boolean clearing;
    private volatile int configured;
    final ThreadLocal<java.util.function.IntConsumer> progress=new ThreadLocal<>();
    private volatile int budget;
    final java.util.concurrent.atomic.LongAdder hits=new java.util.concurrent.atomic.LongAdder();
    final java.util.concurrent.atomic.LongAdder reads=new java.util.concurrent.atomic.LongAdder();

    DesktopArtworkCache(File cache,File home,int gib){
        this(cache,home,gib,engineIdentity());
    }
    private DesktopArtworkCache(File cache,File home,int gib,String engine){
        root=cache.toPath().resolve("artwork-v1");
        workspace=home.toPath().toAbsolutePath().normalize().toString();
        this.engine=engine;
        Arrays.setAll(locks,i->new Object());
        configure(gib);configured=gib;
    }
    // An installer replaces the JAR at the same pathname. Hash its actual
    // bytes once per process, including render code and bundled LUTs, rather
    // than mistaking an unchanged path for an unchanged renderer.
    static String engineIdentity(){return ENGINE_IDENTITY;}
    private static String installedEngineIdentity(){
        try{
            return fingerprint(Path.of(DesktopArtworkCache.class.getProtectionDomain()
                .getCodeSource().getLocation().toURI()));
        }catch(Exception unavailable){
            // A class directory or unreadable binary cannot safely reuse a
            // persistent render produced by an unknown engine.
            return "session-"+UUID.randomUUID();
        }
    }
    private static String fingerprint(Path binary)throws IOException{
        if(!Files.isRegularFile(binary))throw new IOException("Renderer binary unavailable");
        MessageDigest d=sha();
        try(var in=Files.newInputStream(binary)){
            byte[] block=new byte[65536];
            for(int n;(n=in.read(block))!=-1;)d.update(block,0,n);
        }
        return hex(d.digest());
    }
    private void configure(int gib){
        if(!BUDGETS.contains(gib))throw new IllegalArgumentException("Invalid disk cache budget");
        budget=gib;
        perBucket=gib*GIB/used.length;
        for(int i=0;i<used.length;i++)synchronized(locks[i]){used[i]=-1;}
    }
    int budget(){return configured;}
    private static MessageDigest sha(){
        try{return MessageDigest.getInstance("SHA-256");}
        catch(NoSuchAlgorithmException e){throw new AssertionError(e);}
    }
    private static byte[] digest(String value){return sha().digest(value.getBytes(StandardCharsets.UTF_8));}
    private static String hex(byte[] value){return HexFormat.of().formatHex(value);}
    private static boolean directory(Path path){
        try{
            var a=Files.readAttributes(path,BasicFileAttributes.class,LinkOption.NOFOLLOW_LINKS);
            return a.isDirectory()&&!a.isOther()&&!a.isSymbolicLink();
        }catch(IOException|SecurityException e){return false;}
    }
    private Path bucket(int i){return root.resolve(HexFormat.of().toHexDigits((byte)i));}
    private record Item(Path path,long bytes,FileTime last){}
    // Index each shard on first write. Only rescan that shard on eviction.
    private void trim(int i,long incoming)throws IOException{
        Path dir=bucket(i);
        if(!directory(root)||!directory(dir))return;
        List<Item> entries=new ArrayList<>();
        long sum=0;
        try(var files=Files.newDirectoryStream(dir,"*.bin")){
            for(Path file:files){
                if(!file.getFileName().toString().matches("[0-9a-f]{64}\\.bin"))continue;
                var a=Files.readAttributes(file,BasicFileAttributes.class,LinkOption.NOFOLLOW_LINKS);
                if(!a.isRegularFile())continue;
                entries.add(new Item(file,a.size(),a.lastModifiedTime()));
                sum+=a.size();
            }
        }
        if(sum+incoming>perBucket){
            entries.sort(Comparator.comparing(Item::last));
            for(Item item:entries){
                if(sum+incoming<=perBucket)break;
                Files.deleteIfExists(item.path());
                sum-=item.bytes();
            }
        }
        used[i]=sum;
    }
    synchronized void resize(int gib)throws IOException{
        int previous=budget;
        configure(gib);
        if(gib<previous||gib==0){
            try{
                for(int i=0;i<used.length;i++){
                    synchronized(locks[i]){trim(i,0);}
                    if(progress.get()!=null&&(i+1)%16==0)progress.get().accept(i+1);
                }
            }
            catch(IOException e){configure(previous);throw e;}
        }
        if(!clearing)configured=gib;
    }
    synchronized void clear()throws IOException{
        int previous=budget;
        clearing=true;epoch++;
        try{resize(0);}finally{configure(previous);epoch++;clearing=false;}
    }

    // One stable slot per source. Revision and calibration are verified in
    // the checksum so an updated file replaces its old preview in place.
    Entry preview(File file,String variant){
        try{
            var a=Files.readAttributes(file.toPath(),BasicFileAttributes.class);
            if(!a.isRegularFile())return null;
            String slot="preview/"+file.getAbsolutePath();
            return new Entry(slot,variant+"/"+a.fileKey()+"/"+a.creationTime()+"/"+
                a.lastModifiedTime()+"/"+a.size(),0);
        }catch(IOException|SecurityException unavailable){return null;}
    }
    void forget(File file){new Entry("preview/"+file.getAbsolutePath(),"",0).remove();}
    Entry render(String recipe,int size,byte[] source){
        return new Entry("render/"+hex(source)+"/"+recipe,engine,size);
    }
    Entry option(String project,Map<Object,Object> settings,int[] inks){
        if(project==null||!project.matches("[0-9]{12,20}"))throw new IllegalArgumentException("Invalid project");
        return new Entry("option/"+project+"/"+Arrays.toString(inks)+new TreeMap<>(settings),engine,9600);
    }

    final class Entry {
        private final long created=epoch;
        private final int index,length;
        private final Path file;
        private final byte[] key;
        Entry(String slot,String revision,int length){
            byte[] id=digest(workspace+"\n"+slot);
            index=id[0]&255;
            file=bucket(index).resolve(hex(id)+".bin");
            key=digest(hex(id)+"\n"+revision);
            this.length=length;
        }
        private byte[] checksum(byte[] bytes){
            MessageDigest d=sha();d.update(key);return d.digest(bytes);
        }
        private boolean present(){
            return directory(root)&&directory(file.getParent())&&Files.isRegularFile(file,LinkOption.NOFOLLOW_LINKS);
        }
        byte[] load(){
            synchronized(locks[index]){
                try{
                    reads.increment();
                    if(clearing||created!=epoch||budget==0||!present())return null;
                    long n=Files.size(file)-32;
                    if(n<=0||n>MAX_ENTRY||length!=0&&n!=length)return null;
                    try(var in=new DataInputStream(new BufferedInputStream(Files.newInputStream(file)))){
                        byte[] bytes=new byte[(int)n],tag=new byte[32];
                        in.readFully(bytes);in.readFully(tag);
                        if(in.read()!=-1||!MessageDigest.isEqual(tag,checksum(bytes)))return null;
                        hits.increment();
                        // Approximate LRU. Metadata maintenance must never invalidate a hit.
                        try{
                            long now=System.currentTimeMillis();
                            if(now-Files.getLastModifiedTime(file,LinkOption.NOFOLLOW_LINKS).toMillis()>=3600000L)
                                Files.setLastModifiedTime(file,FileTime.fromMillis(now));
                        }catch(IOException|SecurityException ignored){}
                        return bytes;
                    }
                }catch(IOException|SecurityException ignored){return null;}
            }
        }
        void remove(){
            synchronized(locks[index]){
                try{if(present()){Files.deleteIfExists(file);used[index]=-1;}}
                catch(IOException|SecurityException ignored){used[index]=-1;}
            }
        }
        void write(byte[] bytes){
            synchronized(locks[index]){
                if(clearing||created!=epoch||budget==0||bytes==null||bytes.length==0||bytes.length>MAX_ENTRY||
                    length!=0&&length!=bytes.length||bytes.length+32>perBucket)return;
                Path tmp=null;
                try{
                    if(!Files.exists(root,LinkOption.NOFOLLOW_LINKS)){
                        try{Files.createDirectory(root);}catch(FileAlreadyExistsException raced){}
                    }
                    if(!directory(root))return;
                    Path dir=file.getParent();
                    if(!Files.exists(dir,LinkOption.NOFOLLOW_LINKS))Files.createDirectory(dir);
                    if(!directory(dir)||dir.toFile().getUsableSpace()<RESERVE+bytes.length+32)return;
                    if(present()){Files.delete(file);used[index]=-1;}
                    long incoming=bytes.length+32L;
                    if(used[index]<0||used[index]+incoming>perBucket)trim(index,incoming);
                    tmp=Files.createTempFile(dir,"art-",".tmp");
                    try(var out=Files.newOutputStream(tmp)){out.write(bytes);out.write(checksum(bytes));}
                    Files.move(tmp,file,StandardCopyOption.ATOMIC_MOVE,StandardCopyOption.REPLACE_EXISTING);
                    used[index]+=incoming;
                }catch(IOException|SecurityException ignored){used[index]=-1;}
                finally{if(tmp!=null)try{Files.deleteIfExists(tmp);}catch(IOException|SecurityException ignored){}}
            }
        }
    }

    static void selfTest()throws Exception{
        Path temp=Files.createTempDirectory("artwork-test-");
        try{
            File root=temp.toFile(),src=temp.resolve("photo").toFile();
            Files.writeString(src.toPath(),"original");
            var store=new DesktopArtworkCache(root,root,32);
            byte[] data={1,2,3,4};
            var slot=store.preview(src,"test");
            slot.write(data);
            var recent=FileTime.fromMillis(System.currentTimeMillis()-60000);
            Files.setLastModifiedTime(slot.file,recent);
            var stamp=Files.getLastModifiedTime(slot.file);
            if(!Arrays.equals(slot.load(),data)||!stamp.equals(Files.getLastModifiedTime(slot.file)))
                throw new AssertionError("Warm read rewrote timestamp");
            Files.setLastModifiedTime(slot.file,FileTime.fromMillis(1000));
            if(slot.load()==null||Files.getLastModifiedTime(slot.file).toMillis()<=1000)
                throw new AssertionError("Old entry not refreshed");
            var again=new DesktopArtworkCache(root,root,32);
            if(!Arrays.equals(data,again.preview(src,"test").load()))throw new AssertionError("Cold restart");
            if(again.preview(src,"other").load()!=null)throw new AssertionError("Wrong palette");
            Files.writeString(src.toPath(),"new revision");
            if(again.preview(src,"test").load()!=null)throw new AssertionError("Stale artwork");
            slot=again.preview(src,"test");
            slot.write(data);
            Files.write(slot.file,new byte[36]);
            if(slot.load()!=null)throw new AssertionError("Corrupt artwork");
            slot.write(data);
            again.forget(src);
            if(slot.load()!=null)throw new AssertionError("Removed artwork");
            // Simulate replacing an installed JAR in place. The identical
            // logical recipe and source must not resurrect a previous
            // engine's full raster or option thumbnail; same binary is warm.
            Path binary=temp.resolve("installed.jar");
            Files.writeString(binary,"engine A");
            String versionA=fingerprint(binary);
            var oldEngine=new DesktopArtworkCache(root,root,32,versionA);
            byte[] tile=new byte[9600];Arrays.fill(tile,(byte)1);
            var settings=Map.<Object,Object>of("Profile",1);
            int[] inks={1,2,3};
            oldEngine.render("unchanged recipe",4,data).write(data);
            oldEngine.option("123456789012",settings,inks).write(tile);
            var warmEngine=new DesktopArtworkCache(root,root,32,fingerprint(binary));
            if(!Arrays.equals(data,warmEngine.render("unchanged recipe",4,data).load())||
                !Arrays.equals(tile,warmEngine.option("123456789012",settings,inks).load()))
                throw new AssertionError("Same installed renderer must retain its cache");
            Files.writeString(binary,"engine B");
            String versionB=fingerprint(binary);
            if(versionA.equals(versionB))throw new AssertionError("Same-path update identity");
            var newEngine=new DesktopArtworkCache(root,root,32,versionB);
            if(newEngine.render("unchanged recipe",4,data).load()!=null||
                newEngine.option("123456789012",settings,inks).load()!=null)
                throw new AssertionError("Stale previous-engine artwork");
            newEngine.render("unchanged recipe",4,data).write(data);
            newEngine.option("123456789012",settings,inks).write(tile);
            if(!Arrays.equals(data,newEngine.render("unchanged recipe",4,data).load())||
                !Arrays.equals(tile,newEngine.option("123456789012",settings,inks).load()))
                throw new AssertionError("New renderer cache must remain usable");
            System.out.println("Windows artwork cache: same-path engine change invalidates raw and option previews; same engine remains warm");
            var proof=again.render("proof",4,data);
            proof.write(data);
            if(!Arrays.equals(data,proof.load()))throw new AssertionError("Proof parity");
            again.perBucket=16;
            again.trim(proof.index,0);
            if(proof.load()!=null)throw new AssertionError("Disk trim");
            again.resize(32);
            slot.write(data);
            var steps=new ArrayList<Integer>();
            again.progress.set(steps::add);
            again.clear();
            again.progress.remove();
            slot.write(data);
            if(steps.size()!=16||steps.get(15)!=256||Files.exists(slot.file)||again.budget()!=32)throw new AssertionError("Clear");
            again.resize(0);
            slot.write(data);
            if(Files.exists(slot.file)||!Files.readString(src.toPath()).equals("new revision"))
                throw new AssertionError("Disabled cache or altered source");
        }finally{
            try(var paths=Files.walk(temp)){
                for(Path p:paths.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(p);
            }
        }
    }
}
