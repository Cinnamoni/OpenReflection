// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.file.Files;
import java.util.*;

/** Metadata-only discovery avoids reading the entire thumbnail library at startup. */
final class ProjectIndex {
    private final File root;
    ProjectIndex(File root){this.root=root;}
    File file(String id,String suffix){
        if(id==null||!id.matches("[0-9]{12,20}"))throw new IllegalArgumentException("Invalid project");
        return new File(root,id+suffix);
    }
    byte[] thumbnail(String id)throws IOException{
        File thumb=file(id,".thumb");
        return thumb.exists()?Files.readAllBytes(thumb.toPath()):null;
    }
    private File[] newestFirst(){
        File[] files=root.listFiles((dir,name)->name.matches("[0-9]{12,20}\\.json"));
        if(files==null)return new File[0];
        Arrays.sort(files,Comparator.comparingLong(File::lastModified)
            .thenComparing(File::getName).reversed());
        return files;
    }
    // Count only non-favourites. Reserve the just-saved project even if
    // timestamps tie or the device clock was turned back.
    List<String> expired(int limit,Set<String> favourites,String saved){
        List<String> expired=new ArrayList<>();
        if(limit<=0||!file(saved,".json").isFile())return expired;
        int remaining=limit-(favourites.contains(saved)?0:1);
        for(File f:newestFirst()){
            String id=f.getName().split("\\.")[0];
            if(id.equals(saved)||favourites.contains(id))continue;
            if(remaining>0)remaining--;
            else expired.add(id);
        }
        Collections.reverse(expired); // oldest first
        return expired;
    }
    // Originals are immutable. Only read candidates with matching byte counts,
    // on Library entry, never during Home's metadata-only list operation.
    private static final Map<String,String> fingerprints=new LinkedHashMap<String,String>(128,.75f,true){
        protected boolean removeEldestEntry(Map.Entry<String,String> entry){return size()>4096;}
    };
    private static String fingerprint(File image)throws Exception{
        String key=image.getAbsolutePath()+":"+image.length()+":"+image.lastModified();
        synchronized(fingerprints){
            String cached=fingerprints.get(key);
            if(cached!=null)return cached;
        }
        java.security.MessageDigest hash=java.security.MessageDigest.getInstance("SHA-256");
        try(InputStream in=new FileInputStream(image)){
            byte[] buffer=new byte[65536];
            for(int n;(n=in.read(buffer))!=-1;)hash.update(buffer,0,n);
        }
        String value=Arrays.toString(hash.digest());
        synchronized(fingerprints){fingerprints.put(key,value);}
        return value;
    }
    Map<String,String> originals(){
        Map<Long,List<String>> candidates=new HashMap<>();
        for(File state:newestFirst()){
            String id=state.getName().split("[.]")[0];
            long size=file(id,".png").length();
            if(size>0)candidates.computeIfAbsent(size,k->new ArrayList<>()).add(id);
        }
        Map<String,String> result=new HashMap<>();
        for(List<String> ids:candidates.values()){
            if(ids.size()<2)continue;
            Map<String,String> first=new HashMap<>();
            for(String id:ids){
                try{
                    String match=first.putIfAbsent(fingerprint(file(id,".png")),id);
                    if(match!=null){result.put(match,match);result.put(id,match);}
                }catch(Exception ignored){/* Keep unreadable projects individually recoverable. */}
            }
        }
        return result;
    }
    List<Object> list(boolean includeThumbnails)throws IOException{
        List<Object> rows=new ArrayList<>();
        File[] files=newestFirst();
        for(File f:files){
            String id=f.getName().split("\\.")[0];
            File thumb=file(id,".thumb");
            long modified=f.lastModified(),size=f.length()+thumb.length()+file(id,".png").length();
            if(includeThumbnails)rows.add(Arrays.asList(id,modified,thumbnail(id),size));
            else rows.add(Arrays.asList(id,modified,null,size,thumb.exists()?thumb.lastModified():0L));
        }
        return rows;
    }
}
