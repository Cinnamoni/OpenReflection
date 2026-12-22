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
