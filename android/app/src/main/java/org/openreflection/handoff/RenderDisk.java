// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.*;
import java.nio.file.*;
import java.security.*;
import java.util.*;

/** Immutable, checksummed packed pigments. Cache errors are always misses. */
final class RenderDisk {
    private final File file;
    private final int length;
    private final byte[] key;
    private static MessageDigest digest(){
        try{return MessageDigest.getInstance("SHA-256");}
        catch(NoSuchAlgorithmException impossible){throw new AssertionError(impossible);}
    }
    RenderDisk(File root, String recipe, int[] pixels){
        this(root,recipe,pixels.length/2,pixelKey(pixels));
    }
    RenderDisk(File root,String recipe,int size,byte[] source){
        length=size;
        MessageDigest d=digest();
        d.update(recipe.getBytes(java.nio.charset.StandardCharsets.UTF_8));
        key=d.digest(source);
        file=new File(new File(root,"render-v1"),new java.math.BigInteger(1,key).toString(16));
    }
    static void clear(File root){
        File[] entries=new File(root,"render-v1").listFiles();
        if(entries!=null)for(File entry:entries)entry.delete();
    }
    static byte[] pixelKey(int[] pixels){
        MessageDigest d=digest();

        ByteBuffer block=ByteBuffer.allocate(16384);
        IntBuffer ints=block.asIntBuffer();
        for(int i=0;i<pixels.length;i+=ints.capacity()){
            int n=Math.min(ints.capacity(),pixels.length-i);
            ints.clear();ints.put(pixels,i,n);
            d.update(block.array(),0,4*n);
        }
        return d.digest();
    }
    private byte[] checksum(byte[] data){
        MessageDigest d=digest();d.update(key);return d.digest(data);
    }
    byte[] load(){
        if(file.length()!=length+32)return null;
        try(DataInputStream in=new DataInputStream(new BufferedInputStream(new FileInputStream(file)))){
            byte[] data=new byte[length],hash=new byte[32];
            in.readFully(data);in.readFully(hash);
            if(!MessageDigest.isEqual(hash,checksum(data)))return null;
            file.setLastModified(System.currentTimeMillis());
            return data;
        }catch(IOException ignored){return null;}
    }
    void write(byte[] data){
        if(data.length!=length)return;
        File dir=file.getParentFile(),tmp=null;
        try{
            dir.mkdirs();
            tmp=File.createTempFile("render",".tmp",dir);
            try(FileOutputStream out=new FileOutputStream(tmp)){
                out.write(data);out.write(checksum(data));
            }
            Files.move(tmp.toPath(),file.toPath(),StandardCopyOption.ATOMIC_MOVE,StandardCopyOption.REPLACE_EXISTING);
            File[] files=dir.listFiles(f->!f.getName().endsWith(".tmp"));
            if(files==null)return;
            Arrays.sort(files,Comparator.comparingLong(File::lastModified).reversed());
            long used=0;
            for(int i=0;i<files.length;i++)
                if((used+=files[i].length())>24L*1024*1024||i>=96)files[i].delete();
        }catch(IOException ignored){}finally{if(tmp!=null)tmp.delete();}
    }
}
