// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;
import java.security.MessageDigest;
import java.util.zip.InflaterInputStream;

/** Optional local Standard+ grid. No manufacturer app or network required. */
final class PlusPack {
    static final String NAME="StandardPlus.orlut";
    private static final String SHA="708324d48bcb28f60c195fdada7cb3c6de4542b27af101d5ea34f2c59eb223c5";
    private static Panel decode(byte[] packed) throws IOException {
        byte[] hash;
        try {hash=MessageDigest.getInstance("SHA-256").digest(packed);}
        catch(java.security.NoSuchAlgorithmException e){throw new IOException(e);}
        for(int i=0;i<hash.length;i++)
            if((hash[i]&255)!=Integer.parseInt(SHA.substring(i*2,i*2+2),16))
                throw new IOException("Invalid Standard+ pack");
        // ORL1 masks the compressed stream for storage. This is not encryption.
        for(int i=0;i<packed.length-4;i++)packed[i+4]^=(byte)(0xa7+i*73+(i>>8)*31);
        byte[] data=new byte[18+4*262144];
        try(DataInputStream in=new DataInputStream(new InflaterInputStream(
                new ByteArrayInputStream(packed,4,packed.length-4)))){
            in.readFully(data);
            if(in.read()!=-1)throw new IOException("Unexpected Standard+ data");
        }
        return Panel.interpolatedGrid(data);
    }
    private static byte[] read(InputStream input) throws IOException {
        if(input==null)throw new IOException("Cannot read Standard+ pack");
        byte[] bytes=new byte[533534];
        new DataInputStream(input).readFully(bytes);
        if(input.read()!=-1)throw new IOException("Invalid Standard+ pack size");
        return bytes;
    }
    static Panel load(File dir){
        File file=new File(dir,NAME);
        if(!file.isFile())return null;
        try(InputStream in=new FileInputStream(file)){return decode(read(in));}
        catch(IOException e){return null;}
    }
    static Panel install(File dir,InputStream input)throws IOException{
        byte[] bytes=read(input);
        Panel panel=decode(bytes.clone());
        File temp=File.createTempFile("lut",".tmp",dir);
        try{
            Files.write(temp.toPath(),bytes);
            Files.move(temp.toPath(),new File(dir,NAME).toPath(),
                StandardCopyOption.ATOMIC_MOVE,StandardCopyOption.REPLACE_EXISTING);
        }finally{temp.delete();}
        return panel;
    }
    static void remove(File dir)throws IOException{
        Files.deleteIfExists(new File(dir,NAME).toPath());
    }
}
