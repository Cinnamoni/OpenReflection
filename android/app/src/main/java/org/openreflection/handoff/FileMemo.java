// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.io.*;
import java.nio.file.Files;
import java.util.*;

/** Only thumbnails are read from disk. Full transfer rasters are always generated in process. */
final class FileMemo {
    private final File file;
    FileMemo(File root,String project,Map<Object,Object> settings,int[] inks){
        if(!project.matches("[0-9]{12,20}"))throw new IllegalArgumentException();
        String key="2/"+Arrays.toString(inks)+new TreeMap<>(settings);
        try{
            byte[] hash=java.security.MessageDigest.getInstance("SHA-256").digest(key.getBytes("UTF-8"));
            file=new File(new File(root,"tiles"),project+"-"+new java.math.BigInteger(1,hash).toString(16));
        }catch(Exception ex){throw new IllegalStateException(ex);}
    }
    byte[] load(){
        if(file.length()!=9600)return null;
        try{
            byte[] bytes=Files.readAllBytes(file.toPath());
            return bytes.length==9600?bytes:null;
        }catch(IOException e){return null;}
    }
    void write(byte[] data){
        File dir=file.getParentFile();dir.mkdirs();
        try{
            Files.write(file.toPath(),data);
            File[] files=dir.listFiles();
            if(files!=null&&files.length>256){
                Arrays.sort(files,Comparator.comparingLong(File::lastModified));
                for(int i=0;i<files.length-224;i++)files[i].delete();
            }
        }catch(IOException ignored){file.delete();}
    }
    static void remove(File root,String project){
        File[] files=new File(root,"tiles").listFiles();
        if(files!=null)for(File f:files)if(f.getName().startsWith(project+"-"))f.delete();
    }
}
