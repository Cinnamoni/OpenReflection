// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;

/** User-selected Spectra 6 EI41 v1 LUT in private, backup-excluded storage. */
final class PlusPack {
    static final String NAME="StandardPlus.bin";
    private static final int CELLS=64*64*64;
    private static Panel decode(byte[] data) throws IOException {
        ByteBuffer h=ByteBuffer.wrap(data).order(ByteOrder.LITTLE_ENDIAN);
        if(h.getInt()!=0x31344945 || h.getInt()!=1 || h.getInt()!=6 ||
           h.getInt()!=18 || h.getInt()!=3*CELLS || h.getInt()!=CELLS)
            throw new IOException("Expected a six-colour EI41 v1 .bin LUT (64 x 64 x 64)");
        try {
            // Remap the palette/selectors. Our camera exports retain their sampling policy;
            // ordinary EI41 files still use exact trilinear interpolation.
            return CameraLut.imported(data);
        } catch(IllegalArgumentException invalid){
            throw new IOException("Invalid LUT ink index",invalid);
        }
    }
    private static byte[] read(InputStream input) throws IOException {
        if(input==null)throw new IOException("Cannot open LUT file");
        byte[] bytes=new byte[50+4*CELLS];
        try {
            new DataInputStream(input).readFully(bytes);
        } catch(EOFException e){
            throw new IOException("Incomplete EI41 .bin LUT",e);
        }
        if(input.read()!=-1)throw new IOException("Unexpected trailing LUT data");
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
        Panel panel=decode(bytes);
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
