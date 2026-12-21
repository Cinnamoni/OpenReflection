// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;

/** Portable snapshot of a generated My Frame colour table, never an installed/vendor LUT. */
final class CameraLut {
    static final int CELLS=64*64*64, SIZE=50+4*CELLS;
    // EI41 v1 readers already ignore the two reserved words. OpenReflection uses
    // these words to preserve its own original sampling/neutral-guard policy.
    static final int MAGIC=0x3143524f; // ORC1
    static final int GUARD=1, INTERPOLATE=2, EXACT=4, FLAGS=GUARD|INTERPOLATE|EXACT;
    private static final int[] ORDER={0,1,2,3,5,4};
    static byte[] encode(int[] samples){return encode(samples,null);}
    static byte[] encode(int[] samples,CalibrationCache cache){
        if(!DerivedTableBank.validSamples(samples))
            throw new IllegalArgumentException("No valid camera calibration to export");
        return (cache==null?Prism.base().cameraTable(samples):cache.cameraTable(samples)).exportCameraLut();
    }
    static byte[] encodePanel(Panel panel,int flags){
        byte[] bytes=new byte[SIZE];
        ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
            .putInt(0x31344945).putInt(1).putInt(6).putInt(18).putInt(3*CELLS).putInt(CELLS)
            .putInt(MAGIC).putInt(flags);
        // EI41's blue and green indices are the reverse of the internal order.
        for(int i=0;i<6;i++)for(int k=0;k<3;k++)
            bytes[32+3*i+k]=(byte)panel.component(ORDER[i],k);
        for(int i=0;i<CELLS;i++){
            int c=panel.node(i),at=50+3*i;
            bytes[at]=(byte)(c>>>16);bytes[at+1]=(byte)(c>>>8);bytes[at+2]=(byte)c;
            bytes[50+3*CELLS+i]=(byte)ORDER[panel.choose(i)];
        }
        return bytes;
    }
    static Panel imported(byte[] bytes)throws IOException{
        Panel panel=Panel.fromEI41(bytes);
        ByteBuffer header=ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN);
        if(header.getInt(24)!=MAGIC)return panel.importedGrid();
        int flags=header.getInt(28);
        if((flags&~FLAGS)!=0||(flags&EXACT)!=0&&(flags&INTERPOLATE)==0)
            throw new IOException("Unsupported OpenReflection LUT sampling flags");
        return panel.cameraImportedGrid(flags);
    }
    static String filename(String profile,String hardware){
        String name=profile==null?"My Frame":profile;
        name=name.replaceAll("[^\\p{L}\\p{N}._ -]","_").trim();
        if(name.length()>70)name=name.substring(0,70);
        if(name.isEmpty()||name.matches("[. _-]+"))name="Calibration";
        return "OpenReflection-"+("ringlet".equals(hardware)?"Ringlet":"Skipper")+"-"+name+".bin";
    }
}
