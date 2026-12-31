// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.DataInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;

/** Camera-derived Skipper table. This independent resource contains no vendor LUT. */
final class Skipper {
    static final String NAME="Skipper";
    static final int ID=40;
    static final int IDEAL=41, REFINED=42, TONED=43, SMOOTH=44;
    static final String SMOOTH_NAME="Skipper Smooth";
    static final String TONED_NAME="Skipper Toned";

    // Keep Balanced's calibrated error feedback. Substitute only the emitted
    // pigments, so changing a shadow dot cannot shift the following dots.
    // Capture prepared RGB before the renderer overwrites it with ink colours.
    static byte[] luminance(int[] pixels){
        byte[] levels=new byte[pixels.length];
        for(int i=0;i<pixels.length;i++){
            int c=pixels[i];
            levels[i]=(byte)((54*(c>>16&255)+183*(c>>8&255)+19*(c&255)+128)>>8);
        }
        return levels;
    }
    private static boolean substitute(int code,byte level){
        int y=level&255;
        return code==0?y>=32:code==1&&y<=200;
    }
    private static final int[] TONED_INKS={3,2};
    static byte[] tone(int[] pixels,byte[] raw,byte[] levels){
        for(int i=0;i<raw.length;i++){
            int pair=raw[i]&255;
            int left=pair>>>4,right=pair&15;
            if(substitute(left,levels[i*2])){
                int ink=TONED_INKS[left];
                pixels[i*2]=Photo.palette[ink];
                left=Photo.codes[ink];
            }
            if(substitute(right,levels[i*2+1])){
                int ink=TONED_INKS[right];
                pixels[i*2+1]=Photo.palette[ink];
                right=Photo.codes[ink];
            }
            raw[i]=(byte)((left<<4)|right);
        }
        return raw;
    }

    private static final class SmoothHolder {
        static final Panel TABLE=load("smooth.bin",CameraLut.INTERPOLATE|CameraLut.EXACT);
    }
    static Panel smooth(){return SmoothHolder.TABLE;}
    private static final class IdealHolder {
        static final Panel TABLE=load("ideal.bin",CameraLut.INTERPOLATE|CameraLut.EXACT);
    }
    private static final class RefinedHolder {
        static final Panel TABLE=load("refined.bin",CameraLut.INTERPOLATE|CameraLut.EXACT);
    }
    static Panel ideal(){return IdealHolder.TABLE;}
    static Panel refined(){return RefinedHolder.TABLE;}
    private static final class Holder {
        static final Panel TABLE=load("skipper.bin",CameraLut.FLAGS);
    }
    static Panel table(){return Holder.TABLE;}

    private static Panel load(String resource,int flags){
        // Java resources are packaged alongside the Android classes. The
        // same resource is used by the desktop regression tests.
        try(InputStream in=Skipper.class.getResourceAsStream(resource)){
            if(in==null)throw new IOException("Missing bundled Skipper colour table");
            byte[] data=new byte[CameraLut.SIZE];
            new DataInputStream(in).readFully(data);
            if(in.read()!=-1)throw new IOException("Invalid Skipper LUT length");
            ByteBuffer header=ByteBuffer.wrap(data).order(ByteOrder.LITTLE_ENDIAN);
            if(header.getInt()!=0x31344945||header.getInt()!=1||header.getInt()!=6||
                header.getInt()!=18||header.getInt()!=3*CameraLut.CELLS||
                header.getInt()!=CameraLut.CELLS||header.getInt()!=CameraLut.MAGIC||
                header.getInt()!=flags)
                throw new IOException("Invalid Skipper LUT header");
            return CameraLut.imported(data);
        }catch(IOException|IllegalArgumentException e){
            throw new IllegalStateException("Cannot load "+resource,e);
        }
    }
}
