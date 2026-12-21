// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.file.*;
import java.security.MessageDigest;
import java.util.*;
import java.util.function.Supplier;

/** Disposable, private cache of generated tables. The persisted measurements
 *  remain the source of truth. Bump VERSION when any fitting/style math changes. */
final class CalibrationCache {
    private static final String VERSION="calibration-1";
    private static final int MAGIC=0x4f524331, MAX_PAYLOAD=1100000, LIMIT=48;
    private static final long BUDGET=40L*1024*1024;
    final File dir;
    CalibrationCache(File root){dir=new File(root,"calibration-v1");}
    static String key(String kind,int[] samples,String parent){
        try{
            MessageDigest d=digest();
            ByteArrayOutputStream bytes=new ByteArrayOutputStream();
            try(DataOutputStream out=new DataOutputStream(bytes)){
                out.writeUTF(VERSION);out.writeUTF(kind);out.writeUTF(parent);
                out.writeInt(samples==null?0:samples.length);
                if(samples!=null)for(int c:samples)out.writeInt(c);
            }
            return hex(d.digest(bytes.toByteArray()));
        }catch(IOException e){throw new AssertionError(e);}
    }
    private static MessageDigest digest(){
        try{return MessageDigest.getInstance("SHA-256");}
        catch(java.security.NoSuchAlgorithmException impossible){throw new AssertionError(impossible);}
    }
    private static String hex(byte[] a){
        StringBuilder s=new StringBuilder(64);
        for(byte b:a){s.append(Character.forDigit((b>>>4)&15,16));s.append(Character.forDigit(b&15,16));}
        return s.toString();
    }
    private static byte[] checksum(String key,byte[] payload){
        MessageDigest d=digest();d.update(key.getBytes(java.nio.charset.StandardCharsets.US_ASCII));return d.digest(payload);
    }
    File file(String key){
        if(!key.matches("[0-9a-f]{64}"))throw new IllegalArgumentException("Invalid cache key");
        return new File(dir,key+".bin");
    }
    synchronized byte[] read(String key){
        File path=file(key);
        try{
            long size=path.length();
            if(size<40||size>40+MAX_PAYLOAD)return null;
            try(DataInputStream in=new DataInputStream(new BufferedInputStream(new FileInputStream(path)))){
                int magic=in.readInt(),n=in.readInt();
                if(magic!=MAGIC||n<0||n>MAX_PAYLOAD||size!=40L+n)return null;
                byte[] hash=new byte[32],payload=new byte[n];
                in.readFully(hash);in.readFully(payload);
                if(!MessageDigest.isEqual(hash,checksum(key,payload)))return null;
                path.setLastModified(System.currentTimeMillis());return payload;
            }
        }catch(IOException|SecurityException ignored){return null;}
    }
    synchronized void write(String key,byte[] payload){
        if(payload.length>MAX_PAYLOAD)return;
        File destination=file(key),temp=null;
        try{
            if(!dir.isDirectory()&&!dir.mkdirs()&&!dir.isDirectory())return;
            temp=File.createTempFile("tmp-",".part",dir);
            try(DataOutputStream out=new DataOutputStream(new BufferedOutputStream(new FileOutputStream(temp)))){
                out.writeInt(MAGIC);out.writeInt(payload.length);out.write(checksum(key,payload));out.write(payload);
            }
            try{Files.move(temp.toPath(),destination.toPath(),StandardCopyOption.ATOMIC_MOVE,StandardCopyOption.REPLACE_EXISTING);}
            catch(AtomicMoveNotSupportedException e){Files.move(temp.toPath(),destination.toPath(),StandardCopyOption.REPLACE_EXISTING);}
            prune();
        }catch(IOException|SecurityException ignored){/* Recomputable cache; never fail a render. */}
        finally{if(temp!=null)try{temp.delete();}catch(SecurityException ignored){}}
    }
    private void prune(){
        File[] files=dir.listFiles((d,n)->n.matches("[0-9a-f]{64}\\.bin"));
        if(files==null)return;
        Arrays.sort(files,Comparator.comparingLong(File::lastModified).thenComparing(File::getName));
        long size=0;for(File f:files)size+=f.length();
        int remaining=files.length;
        for(File f:files){
            if(size<=BUDGET&&remaining<=LIMIT)break;
            long bytes=f.length();if(f.delete()){size-=bytes;remaining--;}
        }
    }
    Panel panel(String key,Panel[] styles,Supplier<Panel> fallback){
        byte[] bytes=read(key);
        if(bytes!=null){
            Panel table=Panel.fromCache(bytes,styles);
            if(table!=null)return table;
        }
        Panel result=fallback.get();write(key,result.cacheBytes());return result;
    }
    Panel cameraTable(int[] samples){
        Panel standard=Prism.base();
        if(samples.length>6)PigmentModel.of(samples,this);
        return panel(key("camera",samples,standard.contentIdentity()),null,()->standard.cameraTable(samples));
    }
}
