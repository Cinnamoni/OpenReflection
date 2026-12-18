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
    private final File root;
    Projects(File home){ root=new File(home,"projects"); }
    File file(String id,String suffix){
        if(id==null||!id.matches("[0-9]{12,20}"))throw new IllegalArgumentException("Invalid project");
        return new File(root,id+suffix);
    }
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
        if(file(next,".png").exists())throw new IOException("Project already exists");
        for(String suffix:new String[]{".png",".thumb",".json"}){
            File original=file(id,suffix);
            if(original.exists())atomic(file(next,suffix),out->Files.copy(original.toPath(),out));
        }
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
    List<Object> list()throws IOException{
        List<Object> rows=new ArrayList<>();
        File[] files=root.listFiles((dir,name)->name.matches("[0-9]{12,20}\\.json"));
        if(files==null)return rows;
        Arrays.sort(files,Comparator.comparingLong(File::lastModified).reversed());
        for(File f:files){
            String id=f.getName().split("\\.")[0];
            File thumb=file(id,".thumb");
            rows.add(Arrays.asList(id,f.lastModified(),thumb.exists()?Files.readAllBytes(thumb.toPath()):null,
                f.length()+thumb.length()+file(id,".png").length()));
        }
        return rows;
    }
}
