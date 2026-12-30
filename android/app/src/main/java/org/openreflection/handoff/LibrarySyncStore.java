// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.SharedPreferences;
import org.json.*;
import java.io.*;
import java.nio.file.*;
import java.security.MessageDigest;
import java.util.*;
import static java.nio.charset.StandardCharsets.UTF_8;

/** Portable record snapshots. Only the existing studio worker accesses active
 * Library data. Network I/O accesses private, staged files instead. */
final class LibrarySyncStore {
    static final int MAX_RECORDS=20000, MAX_METADATA=128*1024;
    static final long MAX_IMAGE=128L*1024*1024, MAX_THUMB=4L*1024*1024;
    private final File root, state;
    private final LibraryStore library;
    LibrarySyncStore(File root,SharedPreferences prefs){
        this.root=root;state=new File(root,"library-sync");library=new LibraryStore(root,prefs);
    }
    static String identity(String kind,String id){
        if(kind.equals("project")&&id.matches("[0-9]{12,20}")||
            (kind.equals("favorite")||kind.equals("sent"))&&id.matches("[a-f0-9-]{1,200}\\.e13"))
            return kind+"/"+id;
        throw new IllegalArgumentException("Invalid sync identity");
    }
    private static String kind(String key){return key.substring(0,key.indexOf('/'));}
    private static String id(String key){return key.substring(key.indexOf('/')+1);}
    private static String validate(String key){return identity(kind(key),id(key));}
    private static File slot(File root,String area,String key){
        return new File(new File(new File(root,"library-sync"),area),validate(key));
    }
    static String lineage(File root,String key)throws Exception{
        File f=slot(root,"aliases",key);
        return f.isFile()?validate(LibraryStore.read(f).getString("lineage")):key;
    }
    static void suppress(File root,String kind,String id)throws Exception{
        String local;
        try{local=identity(kind,id);}catch(IllegalArgumentException notPortable){return;}
        String key=lineage(root,local);
        File marker=slot(root,"suppressed",key);
        if(!marker.exists())LibraryStore.write(marker,new JSONObject().put("date",System.currentTimeMillis()));
    }
    static void unsuppress(File root,String kind,String id)throws Exception{
        String local;
        try{local=identity(kind,id);}catch(IllegalArgumentException notPortable){return;}
        Files.deleteIfExists(slot(root,"suppressed",lineage(root,local)).toPath());
    }
    void allowReimport(String key)throws Exception{
        validate(key);
        // Importing old recoverable trash only happens once, so an explicit
        // reimport is not immediately undone by the migration on next sync.
        migrateTrash();
        Files.deleteIfExists(slot(root,"suppressed",key).toPath());
        log("reimport allowed",key,"","");
    }
    private boolean suppressed(String key){return slot(root,"suppressed",key).isFile();}
    private File[] parts(String key){
        String id=id(key), kind=kind(key);
        if(kind.equals("project")){
            Projects p=new Projects(root);
            return new File[]{p.file(id,".png"),p.file(id,".thumb"),p.file(id,".json")};
        }
        File raster=library.image(kind.equals("favorite"),id);
        return new File[]{LibraryStore.meta(raster),raster};
    }
    private boolean exists(String key){File[] files=parts(key);return files[files.length-1].isFile();}
    private boolean occupied(String key){for(File f:parts(key))if(f.exists())return true;return false;}
    private void migrateTrash()throws Exception{
        File done=new File(state,"trash-migrated");
        if(done.isFile())return;
        JSONArray deleted=library.deleted(false);
        for(int i=0;i<deleted.length();i++){
            JSONObject r=deleted.getJSONObject(i);
            String k=identity(r.getString("kind"),r.getString("id"));
            if(!exists(k))suppress(root,kind(k),id(k));
        }
        LibraryStore.write(done,new JSONObject().put("version",1));
    }
    List<String> keys()throws Exception{
        recover();
        migrateTrash();
        List<String> out=new ArrayList<>();
        for(Object row:new Projects(root).list(false))out.add(identity("project",(String)((List<?>)row).get(0)));
        for(boolean star:new boolean[]{true,false})for(File f:library.list(star))
            out.add(identity(star?"favorite":"sent",f.getName()));
        if(out.size()>MAX_RECORDS)throw new IOException("Library sync record limit");
        return out;
    }
    private static String hex(byte[] raw){
        StringBuilder s=new StringBuilder(raw.length*2);
        for(byte b:raw)s.append(Integer.toHexString((b&255)+256).substring(1));
        return s.toString();
    }
    static String digest(File f)throws Exception{
        MessageDigest md=MessageDigest.getInstance("SHA-256");
        try(InputStream in=new FileInputStream(f)){
            byte[] b=new byte[LibrarySyncLink.CHUNK];int n;
            while((n=in.read(b))!=-1)md.update(b,0,n);
        }
        return hex(md.digest());
    }
    private static String digest(String text)throws Exception{
        return hex(MessageDigest.getInstance("SHA-256").digest(text.getBytes(UTF_8)));
    }
    // Android and desktop JSON implementations need not iterate keys alike.
    private static String canonical(Object value)throws JSONException{
        if(value instanceof JSONObject){
            JSONObject obj=(JSONObject)value;List<String> keys=new ArrayList<>();
            Iterator<String> iter=obj.keys();while(iter.hasNext())keys.add(iter.next());Collections.sort(keys);
            StringBuilder s=new StringBuilder("{");
            for(String k:keys){if(s.length()>1)s.append(',');s.append(JSONObject.quote(k)).append(':').append(canonical(obj.get(k)));}
            return s.append('}').toString();
        }
        if(value instanceof JSONArray){
            JSONArray arr=(JSONArray)value;StringBuilder s=new StringBuilder("[");
            for(int i=0;i<arr.length();i++){if(i>0)s.append(',');s.append(canonical(arr.get(i)));}
            return s.append(']').toString();
        }
        if(value instanceof String)return JSONObject.quote((String)value);
        return String.valueOf(value);
    }
    static final class Snapshot implements AutoCloseable {
        final File dir;
        final JSONObject offer;
        Snapshot(File dir,JSONObject offer){this.dir=dir;this.offer=offer;}
        File file(int n){return new File(dir,Integer.toString(n));}
        public void close()throws IOException{erase(dir);}
    }
    private static void erase(File dir)throws IOException{
        File[] children=dir.listFiles();if(children!=null)for(File f:children)Files.deleteIfExists(f.toPath());
        Files.deleteIfExists(dir.toPath());
    }
    void cleanupStages()throws IOException{
        File[] files=state.listFiles((dir,name)->name.startsWith("stage-"));
        if(files!=null)for(File file:files)if(file.isDirectory())erase(file);
    }
    File stage()throws IOException{
        if(!state.isDirectory()&&!state.mkdirs())throw new IOException("Cannot create sync storage");
        return Files.createTempDirectory(state.toPath(),"stage-").toFile();
    }
    private static long max(String kind,int part){
        return kind.equals("project")?(part==0?MAX_IMAGE:part==1?MAX_THUMB:MAX_METADATA):
            part==0?MAX_METADATA:Studio.SIZE+8;
    }
    // Snapshot only one record at a time; images are immutable or replaced
    // atomically by the existing store. Hard links avoid duplicate RAM/disk I/O.
    Snapshot snapshot(String key)throws Exception{
        if(!exists(key))return null;
        File dir=stage();
        try{
            String lineage=lineage(root,key);File[] parts=parts(key);
            String k=kind(key);
            JSONObject tags=k.equals("project")?library.tags().optJSONObject(id(key)):null;
            if(tags==null)tags=new JSONObject();
            // The favourite snapshot is the portable positive heart record.
            // Local unpinning must not become a conflicting project edit.
            tags=new JSONObject(tags.toString());tags.remove("star");
            // Sidecars of legacy snapshots are optional; index() lazily adds
            // metadata. Synthesize a stable date without changing the original.
            for(int i=0;i<parts.length;i++){
                File src=parts[i],dest=new File(dir,Integer.toString(i));
                if(!src.isFile()){
                    if(k.equals("project")&&i==1)continue;
                    if(!k.equals("project")&&i==0){
                        byte[] raw=Studio.read(parts[1]);
                        Files.write(dest.toPath(),canonical(new JSONObject().put("date",parts[1].lastModified())
                            .put("hash",hex(MessageDigest.getInstance("SHA-256").digest(raw)))).getBytes(UTF_8));
                        continue;
                    }
                    throw new IOException("Incomplete library record");
                }
                if(src.length()>max(k,i))throw new IOException("Library sync item too large");
                if(!k.equals("project")&&i==0||k.equals("project")&&i==2){
                    JSONObject data=LibraryStore.read(src);
                    if(!k.equals("project")){
                        if(!data.has("date"))data.put("date",parts[1].lastModified());
                        if(!data.has("hash"))data.put("hash",hex(MessageDigest.getInstance("SHA-256").digest(Studio.read(parts[1]))));
                    }
                    Files.write(dest.toPath(),canonical(data).getBytes(UTF_8));
                }else RecoveryFiles.linkOrCopy(src,dest);
            }
            JSONObject offer=new JSONObject().put("lineage",lineage).put("date",parts[parts.length-1].lastModified())
                .put("tags",tags);
            File seen=slot(root,"seen",key);
            if(seen.isFile())offer.put("parent",LibraryStore.read(seen).optString("version"));
            return new Snapshot(dir,offer);
        }catch(Exception e){erase(dir);throw e;}
    }
    static JSONObject describe(Snapshot snap)throws Exception{
        String key=validate(snap.offer.getString("lineage")), k=kind(key);
        JSONArray sizes=new JSONArray(),hashes=new JSONArray();
        for(int i=0;i<(k.equals("project")?3:2);i++){
            File f=snap.file(i);sizes.put(f.exists()?f.length():-1);hashes.put(f.exists()?digest(f):"");
        }
        snap.offer.put("sizes",sizes).put("hashes",hashes);
        snap.offer.put("version",version(snap.offer));
        return snap.offer;
    }
    private static String version(JSONObject offer)throws Exception{
        JSONArray hashes=offer.getJSONArray("hashes");
        // Thumbnail is a cache, not a new editable revision.
        String content=kind(offer.getString("lineage")).equals("project")?
            hashes.getString(0)+hashes.getString(2):hashes.getString(0)+hashes.getString(1);
        return digest(content+canonical(offer.getJSONObject("tags")));
    }
    static String validateOffer(JSONObject offer)throws Exception{
        String key=validate(offer.getString("lineage")), k=kind(key);
        long date=offer.getLong("date");
        if(date<=0||date>8640000000000000L)throw new IOException("Invalid record date");
        JSONObject tags=offer.getJSONObject("tags");
        if(canonical(tags).getBytes(UTF_8).length>MAX_METADATA)throw new IOException("Oversized tags");
        for(Iterator<String> it=tags.keys();it.hasNext();){
            String field=it.next();Object v=tags.get(field);
            if(v!=JSONObject.NULL&&!(v instanceof String||v instanceof Boolean||v instanceof Number))
                throw new IOException("Invalid project tags");
        }
        if(tags.has("star"))throw new IOException("Unexpected local favourite flag");
        for(String field:new String[]{"name","album","notes"})if(tags.has(field)&&!(tags.get(field) instanceof String))
            throw new IOException("Invalid project field");
        if(offer.has("parent")&&!offer.getString("parent").matches("[a-f0-9]{64}"))
            throw new IOException("Invalid parent revision");
        if(!k.equals("project")&&tags.length()!=0)throw new IOException("Unexpected tags");
        JSONArray sizes=offer.getJSONArray("sizes"),hashes=offer.getJSONArray("hashes");
        int count=k.equals("project")?3:2;
        if(sizes.length()!=count||hashes.length()!=count)throw new IOException("Invalid record parts");
        for(int i=0;i<count;i++){
            long n=sizes.getLong(i);String hash=hashes.getString(i);
            if(k.equals("project")&&i==1&&n==-1&&hash.isEmpty())continue;
            if(n<=0||n>max(k,i)||!hash.matches("[a-f0-9]{64}")||
                !k.equals("project")&&i==1&&n!=Studio.SIZE+8)throw new IOException("Invalid part");
        }
        if(!version(offer).equals(offer.getString("version")))throw new IOException("Invalid revision");
        return key;
    }
    void remember(String local,String version)throws Exception{
        File seen=slot(root,"seen",local);
        if(seen.isFile()){
            String previous=LibraryStore.read(seen).getString("version");
            if(previous.equals(version))return;
            if(!previous.equals(version)){
                File ancestors=slot(root,"ancestors",lineage(root,local));
                JSONObject history=LibraryStore.read(ancestors);
                // Bound history per lineage without accepting timestamp-based winners.
                if(history.length()<4096)LibraryStore.write(ancestors,history.put(previous,true));
            }
        }
        LibraryStore.write(seen,new JSONObject().put("version",version));
    }
    private boolean obsolete(String key,String version,Map<String,String> active)throws Exception{
        if(LibraryStore.read(slot(root,"ancestors",key)).has(version))return true;
        for(String local:active.values()){
            File seen=slot(root,"seen",local);
            if(seen.isFile()&&version.equals(LibraryStore.read(seen).optString("version")))return true;
        }
        return false;
    }
    boolean suppressedOffer(JSONObject offer)throws Exception{return suppressed(validateOffer(offer));}
    boolean wanted(JSONObject offer,Map<String,Map<String,String>> known)throws Exception{
        String key=validateOffer(offer);
        Map<String,String> active=known.getOrDefault(key,Collections.emptyMap());
        String version=offer.getString("version");
        return !suppressed(key)&&!active.containsKey(version)&&!obsolete(key,version,active);
    }
    static void verify(Snapshot snap)throws Exception{
        JSONObject o=snap.offer;String key=validateOffer(o);
        JSONArray sizes=o.getJSONArray("sizes"),hashes=o.getJSONArray("hashes");
        for(int i=0;i<sizes.length();i++){
            File f=snap.file(i);long n=sizes.getLong(i);
            if(n==-1){if(f.exists())throw new IOException("Unexpected file");continue;}
            if(f.length()!=n||!digest(f).equals(hashes.getString(i)))throw new IOException("Sync hash mismatch");
        }
        if(kind(key).equals("project")){
            checkPng(snap.file(0));if(snap.file(1).exists())checkPng(snap.file(1));
            validateEdit(parseJson(Files.readAllBytes(snap.file(2).toPath())).getJSONObject("edit"));
        }else{
            byte[] raw=Studio.read(snap.file(1));
            boolean[] valid=new boolean[16];for(int code:Photo.codes)valid[code]=true;
            for(byte b:raw)if(!valid[(b&255)>>4]||!valid[b&15])throw new IOException("Invalid saved raster");
            JSONObject meta=parseJson(Files.readAllBytes(snap.file(0).toPath()));
            if(!hex(MessageDigest.getInstance("SHA-256").digest(raw)).equals(meta.optString("hash")))
                throw new IOException("Invalid raster metadata");
            if(meta.has("project")&&!meta.optString("project").isEmpty())identity("project",meta.getString("project"));
            for(String field:new String[]{"album","frame"})if(meta.has(field)&&!(meta.get(field) instanceof String))
                throw new IOException("Invalid photo metadata");
            if(meta.has("edit"))validateEdit(meta.getJSONObject("edit"));
            long date=meta.getLong("date");
            if(date<0||date>8640000000000000L)throw new IOException("Invalid photo date");
        }
    }
    // Bound nesting before handing authenticated but untrusted text to the
    // Android or desktop JSON parser. A paired device is not a trusted file.
    static JSONObject parseJson(byte[] data)throws Exception{
        if(data.length>LibrarySyncLink.MAX_FRAME)throw new IOException("Oversized JSON");
        String value=new String(data,UTF_8);
        boolean quote=false,escape=false;int depth=0;
        for(int i=0;i<value.length();i++){
            char c=value.charAt(i);
            if(quote){if(escape)escape=false;else if(c=='\\')escape=true;else if(c=='"')quote=false;}
            else if(c=='"')quote=true;
            else if(c=='['||c=='{'){if(++depth>32)throw new IOException("Nested sync JSON");}
            else if(c==']'||c=='}'){if(--depth<0)throw new IOException("Invalid sync JSON");}
        }
        if(quote||depth!=0)throw new IOException("Invalid sync JSON");
        return new JSONObject(value);
    }
    private static void validateEdit(JSONObject edit)throws Exception{
        if(edit.length()>1024)throw new IOException("Too many edit fields");
        for(Iterator<String> it=edit.keys();it.hasNext();){
            Object value=edit.get(it.next());
            if(!(value instanceof Number)||!Double.isFinite(((Number)value).doubleValue()))
                throw new IOException("Invalid edit value");
        }
    }
    private static void checkPng(File f)throws IOException{
        try(DataInputStream in=new DataInputStream(new BufferedInputStream(new FileInputStream(f)))){
            if(in.readLong()!=0x89504e470d0a1a0aL)throw new IOException("Invalid PNG");
            long left=f.length()-8;boolean first=true,idat=false;
            byte[] buffer=new byte[LibrarySyncLink.CHUNK];
            while(left>=12){
                int n=in.readInt(),type=in.readInt();left-=12;
                if(n<0||n>left)throw new IOException("Invalid PNG chunk");
                java.util.zip.CRC32 crc=new java.util.zip.CRC32();
                crc.update(java.nio.ByteBuffer.allocate(4).putInt(type).array());
                if(first){
                    if(n!=13||type!=0x49484452)throw new IOException("Invalid PNG header");
                    in.readFully(buffer,0,n);crc.update(buffer,0,n);
                    java.nio.ByteBuffer header=java.nio.ByteBuffer.wrap(buffer);
                    int w=header.getInt(),h=header.getInt();
                    if(w<=0||h<=0||w>4096||h>4096)throw new IOException("Invalid PNG dimensions");
                    first=false;
                }else{
                    int remaining=n;
                    while(remaining>0){int size=Math.min(remaining,buffer.length);in.readFully(buffer,0,size);crc.update(buffer,0,size);remaining-=size;}
                }
                if(Integer.toUnsignedLong(in.readInt())!=crc.getValue())throw new IOException("Invalid PNG CRC");
                left-=n;
                if(type==0x49444154)idat=true;
                if(type==0x49454e44&&n==0&&left==0&&idat)return;
            }
            throw new IOException("Incomplete PNG");
        }
    }
    private String conflictKey(String key,String version,long date,int attempt)throws Exception{
        String h=digest(key+":"+version+":"+attempt);
        if(kind(key).equals("project")){
            // Separate numeric ID namespace; normal projects use 16 digits.
            String number=new java.math.BigInteger(h.substring(0,16),16)
                .mod(java.math.BigInteger.valueOf(900_000_000_000_000_000L))
                .add(java.math.BigInteger.valueOf(100_000_000_000_000_000L)).toString();
            return identity("project",number);
        }
        return identity(kind(key),(kind(key).equals("sent")?date+"-":"")+h+".e13");
    }
    record Payload(String local,int part){}
    void indexPayload(JSONObject offer,String key,Map<String,Payload> payloads)throws Exception{
        int part=kind(key).equals("project")?0:1;
        payloads.putIfAbsent(offer.getJSONArray("hashes").getString(part),new Payload(key,part));
    }
    // Called on the studio worker. The immutable payload is staged and
    // independently checked against its advertised size and SHA-256 later.
    boolean reuse(Payload payload,File destination)throws Exception{
        if(payload==null)return false;
        File file=parts(payload.local())[payload.part()];
        if(!file.isFile())return false;
        RecoveryFiles.linkOrCopy(file,destination);return true;
    }
    // One record transaction, with rollback data committed before touching
    // active files. Recover at host start and before any new sync. An absent
    // manifest means no active data was changed.
    private File pending(){return new File(state,"pending");}
    private void atomicCopy(File from,File to)throws IOException{
        android.util.AtomicFile file=new android.util.AtomicFile(to);
        FileOutputStream output=file.startWrite();
        try{Files.copy(from.toPath(),output);file.finishWrite(output);}
        catch(IOException|RuntimeException e){file.failWrite(output);throw e;}
    }
    void recover()throws Exception{
        File dir=pending(),manifest=new File(dir,"manifest");
        if(!dir.exists())return;
        if(manifest.isFile()){
            JSONObject journal=LibraryStore.read(manifest);
            String key=validate(journal.getString("target"));
            File[] files=parts(key);
            JSONArray present=journal.getJSONArray("present");
            if(present.length()!=files.length)throw new IOException("Invalid sync recovery");
            for(int i=0;i<files.length;i++){
                if(present.getBoolean(i)){
                    File backup=new File(dir,Integer.toString(i));
                    if(!backup.isFile())throw new IOException("Missing sync rollback data");
                    atomicCopy(backup,files[i]);files[i].setLastModified(backup.lastModified());
                }else Files.deleteIfExists(files[i].toPath());
            }
            if(kind(key).equals("project")){
                JSONObject all=library.tags();
                if(journal.has("tags"))all.put(id(key),journal.getJSONObject("tags"));else all.remove(id(key));
                library.tags(all);
            }
            if(!journal.optBoolean("hadAlias"))Files.deleteIfExists(slot(root,"aliases",key).toPath());
            if(journal.has("seen"))LibraryStore.write(slot(root,"seen",key),new JSONObject().put("version",journal.getString("seen")));
            else Files.deleteIfExists(slot(root,"seen",key).toPath());
            log("recovered",journal.getString("lineage"),"",key);
            Files.delete(manifest.toPath());
        }
        erase(dir);
    }
    void prepare(String target,String lineage)throws Exception{
        File dir=pending();
        Files.createDirectories(state.toPath());
        if(!dir.mkdir())throw new IOException("Previous sync recovery pending");
        File[] files=parts(target);JSONArray present=new JSONArray();
        JSONObject journal=new JSONObject().put("target",target).put("lineage",lineage)
            .put("hadAlias",slot(root,"aliases",target).isFile());
        if(kind(target).equals("project"))journal.put("tags",library.tags().optJSONObject(id(target)));
        File seen=slot(root,"seen",target);
        if(seen.isFile())journal.put("seen",LibraryStore.read(seen).getString("version"));
        for(int i=0;i<files.length;i++){
            boolean exists=files[i].isFile();present.put(exists);
            if(exists)RecoveryFiles.linkOrCopy(files[i],new File(dir,Integer.toString(i)));
        }
        LibraryStore.write(new File(dir,"manifest"),journal.put("present",present));
    }
    private void commit()throws IOException{
        Files.delete(new File(pending(),"manifest").toPath());
        // Once the manifest is gone, recovery does not roll back a completed
        // transaction, even if the backup cleanup itself is interrupted.
        try{erase(pending());}catch(IOException deferred){}
    }
    String install(Snapshot snap,Map<String,Map<String,String>> known)throws Exception{
        JSONObject offer=snap.offer;String key=validateOffer(offer),version=offer.getString("version");
        if(!wanted(offer,known))return "skipped";
        Map<String,String> revisions=known.computeIfAbsent(key,ignored->new HashMap<>());
        String parent=offer.optString("parent"),target=key;
        boolean update=false,conflict=occupied(key)||!revisions.isEmpty();
        if(revisions.size()==1&&revisions.containsKey(parent)){
            String previous=revisions.get(parent);
            try(Snapshot current=snapshot(previous)){
                if(current!=null){
                    JSONObject before=describe(current);
                    JSONArray a=before.getJSONArray("hashes"),b=offer.getJSONArray("hashes");
                    int payload=kind(key).equals("project")?0:1;
                    // Only a verified descendant with the same immutable
                    // source/raster may replace its predecessor in place.
                    if(before.getString("version").equals(parent)&&a.getString(payload).equals(b.getString(payload))){
                        target=previous;update=true;conflict=false;
                    }
                }
            }
        }
        if(conflict){
            int i=0;do{target=conflictKey(key,version,offer.getLong("date"),i++);}while(occupied(target)&&i<100);
            if(occupied(target))throw new IOException("Conflict identity unavailable");
        }
        File[] files=parts(target);
        try{
            prepare(target,key);
            if(!target.equals(key))LibraryStore.write(slot(root,"aliases",target),new JSONObject().put("lineage",key));
            for(int i=0;i<files.length;i++){
                if(i==files.length-1&&kind(key).equals("project")){
                    JSONObject all=library.tags(),previous=all.optJSONObject(id(target));
                    JSONObject tags=new JSONObject(offer.getJSONObject("tags").toString());
                    if(previous!=null&&previous.optBoolean("star"))tags.put("star",true);
                    all.put(id(target),tags);library.tags(all);
                }
                if(update&&(kind(key).equals("project")?i==0:i==1))continue; // immutable payload
                if(!snap.file(i).exists()){
                    if(update&&kind(key).equals("project")&&i==1)Files.deleteIfExists(files[i].toPath());
                    continue;
                }
                File dst=files[i];Files.createDirectories(dst.toPath().getParent());
                boolean immutable=kind(key).equals("project")?i==0:i==1;
                if(immutable&&!update){
                    try{Files.createLink(dst.toPath(),snap.file(i).toPath());}
                    catch(IOException|UnsupportedOperationException noHardLinks){atomicCopy(snap.file(i),dst);}
                }else{
                    atomicCopy(snap.file(i),dst);dst.setLastModified(offer.getLong("date"));
                }
            }
            remember(target,version);
            commit();
        }catch(Exception e){recover();throw e;}
        if(update)revisions.remove(parent);
        revisions.put(version,target);
        String outcome=conflict?"conflict":update?"updated":"imported";
        if(kind(key).equals("favorite")){
            String project=LibraryStore.read(parts(target)[0]).optString("project");
            if(!project.isEmpty())library.mark(project,true);
        }
        log(outcome,key,version,target);
        return outcome;
    }
    // Bounded, private, structured audit; never includes photos, titles,
    // recipes, pairing codes or addresses. Rotate instead of losing all history.
    void log(String outcome,String key,String version,String local)throws Exception{
        Files.createDirectories(state.toPath());
        File log=new File(state,"history.ndjson");
        if(log.length()>1024*1024)Files.move(log.toPath(),new File(state,"history.previous").toPath(),StandardCopyOption.REPLACE_EXISTING);
        byte[] row=(new JSONObject().put("date",System.currentTimeMillis()).put("outcome",outcome)
            .put("lineage",key).put("version",version).put("local",local).toString()+"\n").getBytes(UTF_8);
        try(FileOutputStream out=new FileOutputStream(log,true)){out.write(row);out.getFD().sync();}
        if(outcome.equals("success"))LibraryStore.write(new File(state,"last-success"),
            new JSONObject().put("date",System.currentTimeMillis()).put("outcome","success"));
    }
    String history()throws Exception{
        File log=new File(state,"history.ndjson");JSONArray result=new JSONArray();
        boolean success=false;
        for(File file:new File[]{log,new File(state,"history.previous")})if(file.exists()){
            List<String> lines=Files.readAllLines(file.toPath(),UTF_8);
            for(int i=lines.size()-1;i>=0&&result.length()<100;i--)
                try{
                    JSONObject row=new JSONObject(lines.get(i));result.put(row);
                    success|=row.optString("outcome").equals("success");
                }catch(JSONException damaged){/* incomplete trailing log */}
        }
        File last=new File(state,"last-success");
        if(!success&&last.isFile())result.put(LibraryStore.read(last));
        return result.toString();
    }
}
