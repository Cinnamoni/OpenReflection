// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.SharedPreferences;
import android.util.AtomicFile;
import org.json.*;
import java.io.*;
import java.nio.file.Files;
import java.util.*;
import static java.nio.charset.StandardCharsets.UTF_8;

/** Called on the studio worker. Legacy e13 and project paths stay readable.
 * Each delivery is a separate directory entry. Hard links share the immutable
 * packed pixels, so deleting one record cannot invalidate another. */
final class LibraryStore {
    private final File root,bin;
    private final Projects projects;
    private final SharedPreferences prefs;
    LibraryStore(File root,SharedPreferences prefs){
        this.root=root;this.prefs=prefs;projects=new Projects(root);
        bin=new File(root,"recently-deleted");
    }
    private File folder(boolean star){return new File(root,star?"favourites":"sent");}
    File image(boolean star,String name){
        if(!name.matches("[a-f0-9-]+[.]e13"))throw new IllegalArgumentException();
        return new File(folder(star),name);
    }
    static File meta(File f){return new File(f+".meta");}
    static JSONObject read(File f)throws Exception{
        if(!f.exists()&&!new File(f+".bak").exists())return new JSONObject();
        return new JSONObject(new String(new AtomicFile(f).readFully(),UTF_8));
    }
    static void write(File f,JSONObject data)throws Exception{
        AtomicFile file=new AtomicFile(f);
        FileOutputStream out=file.startWrite();
        try{out.write(data.toString().getBytes(UTF_8));file.finishWrite(out);}
        catch(Exception e){file.failWrite(out);throw e;}
    }
    JSONObject tags()throws Exception{return new JSONObject(prefs.getString("projectTags","{}"));}
    void tags(JSONObject all)throws Exception{
        if(!prefs.edit().putString("projectTags",all.toString()).commit())throw new IOException("Project metadata");
    }
    void mark(String id,boolean keep)throws Exception{
        if(id.isEmpty()||!projects.file(id,".json").exists())return;
        JSONObject all=tags(),fields=all.optJSONObject(id);
        if(fields==null)fields=new JSONObject();
        if(keep)fields.put("star",true);else fields.remove("star");
        all.put(id,fields);tags(all);
    }
    File[] list(boolean stars){
        File[] files=Studio.list(folder(stars));
        if(stars){
            Map<File,Long> dates=new HashMap<>();
            for(File f:files)dates.put(f,added(f));
            Arrays.sort(files,(a,b)->Long.compare(dates.get(b),dates.get(a)));
        }
        return files;
    }
    private long added(File f){return meta(f).exists()?meta(f).lastModified():f.lastModified();}
    private static String hash(byte[] raw)throws Exception{
        StringBuilder id=new StringBuilder();
        for(byte b:java.security.MessageDigest.getInstance("SHA-256").digest(raw))
            id.append(Integer.toHexString((b&255)+256).substring(1));
        return id.toString();
    }
    private File match(String key,byte[] raw)throws Exception{
        File favorite=image(true,key+".e13");
        // A matching filename alone must not make a damaged favorite a
        // prerequisite for recording an otherwise valid new delivery.
        try{if(favorite.exists()&&Arrays.equals(Studio.read(favorite),raw))return favorite;}
        catch(IOException damaged){/* Preserve the favorite; try history or fresh pixels. */}
        for(File f:list(false)){
            // Metadata is only a deduplication hint. A damaged sidecar
            // must not prevent recording this or any later delivery. Fall
            // back to the checked packed pixels without rewriting the sidecar.
            try{if(meta(f).exists()&&!key.equals(read(meta(f)).optString("hash")))continue;}
            catch(IOException|JSONException damaged){/* Compare the actual artwork below. */}
            try{if(Arrays.equals(Studio.read(f),raw))return f;}
            catch(IOException damaged){/* keep unreadable history independent */}
        }
        return null;
    }
    int limit(){return prefs.getInt("sentLimit",24);}
    String record(boolean star,byte[] raw,JSONObject details)throws Exception{
        String key=hash(raw);
        long now=System.currentTimeMillis();
        File dest=image(star,(star?key:now+"-"+UUID.randomUUID())+".e13");
        JSONObject info=new JSONObject(details.toString()).put("hash",key).put("date",now);
        if(!dest.exists()){
            folder(star).mkdirs();
            File existing=match(key,raw);
            if(existing!=null)RecoveryFiles.linkOrCopy(existing,dest);
            if(!dest.exists())Studio.write(folder(star),raw,dest);
            write(meta(dest),info);
        }else{
            JSONObject old=read(meta(dest));
            if(!old.has("project")&&info.has("project"))write(meta(dest),info);
        }
        if(star){LibrarySyncStore.unsuppress(root,"favorite",dest.getName());mark(info.optString("project"),true);}
        else if(limit()>0){
            int kept=1;
            for(File f:list(false))if(!f.equals(dest)&&kept++>=limit())trash("sent",f.getName());
        }
        return dest.getName();
    }
    private File[] parts(String kind,String id){
        if(kind.equals("project"))return new File[]{projects.file(id,".png"),projects.file(id,".thumb"),projects.file(id,".json")};
        if(!kind.equals("favorite")&&!kind.equals("sent"))throw new IllegalArgumentException();
        File f=image(kind.equals("favorite"),id);
        return new File[]{meta(f),f};
    }
    private File entry(String key){
        if(!key.matches("[a-f0-9-]{36}"))throw new IllegalArgumentException();
        return new File(bin,key);
    }
    // An unreadable favorite association is unknown, not an unstarred
    // project. Never remove project protection based on damaged metadata.
    private static String favoriteProject(File sidecar)throws Exception{
        try{
            Object project=read(sidecar).opt("project");
            if(project==null||project==JSONObject.NULL)return "";
            if(project instanceof String&&(project.equals("")||((String)project).matches("[0-9]{12,20}")))
                return (String)project;
            return null;
        }catch(IOException|JSONException damaged){return null;}
    }
    // Stage every part before removing anything. The manifest commits the
    // recovery copy. Interrupted copies never replace an active file.
    String trash(String kind,String id)throws Exception{
        File[] files=parts(kind,id);
        if(!files[files.length-1].isFile())throw new FileNotFoundException();
        JSONObject rec=new JSONObject().put("kind",kind).put("id",id).put("date",System.currentTimeMillis());
        if(kind.equals("project"))rec.put("tags",tags().optJSONObject(id));
        File dst=entry(UUID.randomUUID().toString());
        if(!dst.mkdirs())throw new IOException();
        try{
            RecoveryFiles.stage(files,dst);
            write(new File(dst,"manifest"),rec);
            LibrarySyncStore.suppress(root,kind,id);
        }catch(Exception e){erase(dst);throw e;}
        for(int i=files.length-1;i>=0;i--)Files.deleteIfExists(files[i].toPath());
        if(kind.equals("project")){
            JSONObject all=tags();all.remove(id);tags(all);
        }else if(kind.equals("favorite")){
            String project=favoriteProject(new File(dst,id+".meta"));
            if(project!=null&&!project.isEmpty()){
                boolean keep=false;
                for(File f:list(true)){
                    String associated=favoriteProject(meta(f));
                    if(associated==null||project.equals(associated)){keep=true;break;}
                }
                if(!keep)mark(project,false);
            }
        }
        return dst.getName();
    }
    private void erase(File dir)throws IOException{
        File[] parts=dir.listFiles();
        if(parts!=null)for(File f:parts)Files.deleteIfExists(f.toPath());
        Files.deleteIfExists(dir.toPath());
    }
    void restore(String token,boolean purge)throws Exception{
        File dir=entry(token);
        if(purge){erase(dir);return;}
        JSONObject rec=read(new File(dir,"manifest"));
        String kind=rec.getString("kind"),id=rec.getString("id");
        File[] files=parts(kind,id);
        RecoveryFiles.restore(files,dir);
        if(kind.equals("project")){
            JSONObject all=tags();all.put(id,rec.optJSONObject("tags"));tags(all);
        }else if(kind.equals("favorite")){
            String project=favoriteProject(meta(files[1]));
            if(project!=null)mark(project,true);
        }
        LibrarySyncStore.unsuppress(root,kind,id);
        erase(dir);
    }
    JSONArray deleted(boolean clean)throws Exception{
        JSONArray out=new JSONArray();
        File[] dirs=bin.listFiles();
        if(dirs!=null)for(File d:dirs){
            File file=new File(d,"manifest");
            if(!file.exists())continue;
            JSONObject r;
            long date;
            try{
                r=read(file);
                // A damaged manifest is not a valid restore or expiry
                // instruction. Preserve every part and continue listing
                // independent recovery records and active artwork.
                entry(d.getName());
                parts(r.getString("kind"),r.getString("id"));
                Object stamp=r.get("date");
                if(!(stamp instanceof Integer||stamp instanceof Long))continue;
                date=((Number)stamp).longValue();
                if(date<=0||date>8640000000000000L)continue;
                if(r.has("tags")&&!r.isNull("tags")){
                    JSONObject tag=r.getJSONObject("tags");
                    if(tag.has("name")&&!tag.isNull("name")&&!(tag.get("name") instanceof String))continue;
                }
            }catch(IOException|JSONException|IllegalArgumentException damaged){continue;}
            if(clean&&System.currentTimeMillis()-date>=7L*86400000){erase(d);continue;}
            out.put(r.put("token",d.getName()).put("size",size(d)));
        }
        return out;
    }
    static long size(File dir){
        if(!dir.isDirectory())return dir.length();
        long bytes=0;File[] children=dir.listFiles();
        if(children!=null)for(File f:children)bytes+=size(f);
        return bytes;
    }
    // JSON syntax alone does not establish the types consumed by the Library.
    // Treat malformed indexed metadata like an unreadable sidecar, without
    // rewriting it or trusting associations taken from a damaged record.
    private static boolean indexMetadataValid(JSONObject info){
        if(info.has("date")||info.has("hash")){
            Object date=info.opt("date");
            if(!(date instanceof Integer||date instanceof Long))return false;
            long stamp=((Number)date).longValue();
            if(stamp<0||stamp>8640000000000000L)return false;
        }
        for(String key:new String[]{"hash","project","frame","album"}){
            Object field=info.opt(key);
            if(field!=null&&field!=JSONObject.NULL&&!(field instanceof String))return false;
        }
        Object created=info.opt("created");
        if(created!=null&&created!=JSONObject.NULL&&!(created instanceof Integer||created instanceof Long))return false;
        return true;
    }
    private void grouping(JSONObject result)throws Exception{
        result.put("originals",new JSONObject(new ProjectIndex(new File(root,"projects")).originals()));
        try{result.put("stacks",new JSONObject(prefs.getString("libraryStacks","{}")));}
        catch(JSONException ignored){}
    }

    // Home needs only the active shelf. Avoid trash maintenance, raster
    // hashing and legacy metadata writes while browsing recent projects.
    String homeGroups(int tab)throws Exception{
        JSONObject result=new JSONObject();
        grouping(result);
        JSONArray rows=new JSONArray();
        if(tab==1||tab==2){
            boolean star=tab==1;
            for(File f:Studio.list(folder(star))){
                JSONObject info;
                try{info=read(meta(f));}
                catch(Exception ignored){info=new JSONObject();}
                rows.put(new JSONObject().put("kind",star?"favorite":"sent").put("id",f.getName())
                    .put("project",info.optString("project","")).put("date",info.optLong("date",f.lastModified())));
            }
        }
        return result.put("photos",rows).toString();
    }

    String index()throws Exception{
        JSONObject result=new JSONObject().put("tags",tags()).put("trash",deleted(true)).put("limit",limit());
        // Browsing preferences are independent of project tags and recipes.
        // An invalid preference must never prevent the library from opening.
        grouping(result);
        try{result.put("browse",new JSONObject(prefs.getString("libraryBrowse","{}")));}
        catch(JSONException ignored){}
        JSONArray rows=new JSONArray();
        for(boolean star:new boolean[]{true,false})for(File f:list(star)){
            JSONObject info;
            boolean unreadable=false;
            try{
                info=read(meta(f));
                if(!indexMetadataValid(info))throw new JSONException("Invalid indexed photo metadata");
            }catch(IOException|JSONException damaged){
                // One unreadable sidecar must not hide the entire Library.
                // Keep its artwork accessible using filesystem information;
                // retain the damaged metadata verbatim for possible recovery.
                info=new JSONObject().put("date",f.lastModified());
                unreadable=true;
            }
            if(!unreadable&&!info.has("hash")){
                // Lazy index only. Never rename, prune or rewrite legacy images.
                try{
                    info.put("hash",hash(Studio.read(f))).put("date",f.lastModified());
                    write(meta(f),info);meta(f).setLastModified(f.lastModified());
                }catch(IOException bad){info.put("date",f.lastModified());}
            }
            rows.put(info.put("kind",star?"favorite":"sent").put("id",f.getName()).put("size",f.length()));
        }
        return result.put("photos",rows).toString();
    }
}
