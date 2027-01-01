// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.util.AtomicFile;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.*;

/** Private working images. Only the editor worker reads or writes this store. */
final class Projects {
    private final ProjectIndex index;
    Projects(File home){ index=new ProjectIndex(new File(home,"projects")); }
    File file(String id,String suffix){return index.file(id,suffix);}
    private interface Writer {void write(OutputStream stream)throws IOException;}
    private void atomic(File dest,Writer writer)throws IOException{
        AtomicFile file=new AtomicFile(dest);
        FileOutputStream out=file.startWrite();
        try{writer.write(out);file.finishWrite(out);}
        catch(IOException|RuntimeException|Error e){file.failWrite(out);throw e;}
    }
    void save(String id,Bitmap source,String state,byte[] thumb)throws IOException{
        if(source==null||state==null)throw new IOException("Missing photo");
        File image=file(id,".png");
        if(!image.exists())atomic(image,out->{
            if(!source.compress(Bitmap.CompressFormat.PNG,100,out))throw new IOException("Cannot save photo");
        });
        if(thumb!=null)atomic(file(id,".thumb"),out->out.write(thumb));
        atomic(file(id,".json"),out->out.write(state.getBytes(StandardCharsets.UTF_8)));
    }
    void copy(String id,String next)throws IOException{
        File photo=file(id,".png");
        if(!photo.isFile()||photo.length()==0)throw new IOException("Missing project photo");
        try{new org.json.JSONObject(read(id)).getJSONObject("edit");}
        catch(org.json.JSONException e){throw new IOException("Invalid project state",e);}
        String[] parts={".png",".thumb",".json"};
        for(String suffix:parts){
            File target=file(next,suffix);
            if(target.exists()||new File(target+".bak").exists())throw new IOException("Project already exists");
        }
        // The index reads JSON. Publish it last, after both image writes.
        boolean published=false;
        try{
            for(String suffix:parts){
                File original=file(id,suffix);
                if(suffix.equals(".thumb")&&!original.exists())continue;
                atomic(file(next,suffix),out->Files.copy(original.toPath(),out));
                if(file(next,suffix).length()!=original.length())throw new IOException("Incomplete copy");
            }
            published=true;
        }finally{if(!published)delete(next);}
    }
    void delete(String id){
        for(String suffix:new String[]{".json",".thumb",".png"})new AtomicFile(file(id,suffix)).delete();
    }
    String read(String id)throws IOException{
        return new String(new AtomicFile(file(id,".json")).readFully(),StandardCharsets.UTF_8);
    }
    Bitmap open(String id)throws IOException{
        Bitmap b=BitmapFactory.decodeFile(file(id,".png").getAbsolutePath());
        if(b==null)throw new IOException("Cannot read project image");
        return b;
    }
    List<Object> list(boolean includeThumbnails)throws IOException{
        return index.list(includeThumbnails);
    }
    List<String> expired(int limit,Set<String> favourites,String saved){
        return index.expired(limit,favourites,saved);
    }
    byte[] thumbnail(String id)throws IOException{return index.thumbnail(id);}
}
