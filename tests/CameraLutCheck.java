// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.file.Files;
import java.util.Arrays;
import java.util.Random;

final class CameraLutCheck {
    private static int[] samples(int count){
        int[] p=Arrays.copyOf(Studio.PAPER,count);
        // Simulated nonlinear measurements, independent of any vendor LUT.
        p[3]=0xffac4842;p[4]=0xff464e8c;
        for(int i=6;i<count;i++){
            int color=0xff000000;
            for(int s=0;s<=16;s+=8)
                color|=Render.clip((int)Math.round(CalibrationSheet.reference(i,p,s,false))+(i*3+s)%9-4)<<s;
            p[i]=color;
        }
        return p;
    }
    private static void reject(java.io.File dir,byte[] bytes)throws IOException{
        try{PlusPack.install(dir,new ByteArrayInputStream(bytes));throw new AssertionError("Invalid LUT accepted");}
        catch(IOException expected){}
    }
    public static void main(String[] args)throws IOException{
        File dir=Files.createTempDirectory("camera-lut-test").toFile();
        try{
            byte[] previous=null;String previousIdentity=null;
            for(int count:new int[]{6,51,96}){
                int[] p=samples(count),unchanged=p.clone();
                Panel original=Prism.base().cameraTable(p);
                byte[] bytes=CameraLut.encode(p);
                assert Arrays.equals(p,unchanged);
                assert bytes.length==1048626;
                ByteBuffer header=ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN);
                assert header.getInt()==0x31344945&&header.getInt()==1;
                assert header.getInt()==6&&header.getInt()==18;
                assert header.getInt()==786432&&header.getInt()==262144;
                assert header.getInt()==CameraLut.MAGIC&&header.getInt()==CameraLut.GUARD;
                assert previous==null||!Arrays.equals(previous,bytes):"Different calibration must produce a different LUT";
                assert Arrays.equals(bytes,CameraLut.encode(p)):"Export must be deterministic";
                Panel restored=PlusPack.install(dir,new ByteArrayInputStream(bytes));
                assert restored.contentIdentity().equals(original.contentIdentity());
                assert previousIdentity==null||!previousIdentity.equals(restored.contentIdentity());
                assert !restored.usesVerifiedGrid();
                for(int i=0;i<6;i++)for(int k=0;k<3;k++)assert restored.component(i,k)==original.component(i,k);
                for(int i=0;i<262144;i++){
                    assert restored.node(i)==original.node(i);
                    assert restored.choose(i)==original.choose(i);
                }
                Random random=new Random(712);
                for(int i=0;i<100000;i++){
                    int c=0xff000000|random.nextInt(1<<24);
                    assert restored.mapped(c)==original.mapped(c);
                }
                int[] pixels=new int[120*160];
                for(int i=0;i<pixels.length;i++){
                    int l=i&255;
                    pixels[i]=i%3==0?Ultra.rgb(l,l,l):0xff000000|random.nextInt(1<<24);
                }
                assert Arrays.equals(original.raster(pixels.clone(),100,0),restored.raster(pixels.clone(),100,0));
                assert Arrays.equals(original.brightness(-5).raster(pixels.clone(),100,0),
                    restored.brightness(-5).raster(pixels.clone(),100,0));
                assert PlusPack.load(dir).contentIdentity().equals(original.contentIdentity());
                previous=bytes;previousIdentity=restored.contentIdentity();
            }
            byte[] invalid=previous.clone();
            ByteBuffer.wrap(invalid).order(ByteOrder.LITTLE_ENDIAN).putInt(28,128);
            reject(dir,invalid);
            reject(dir,Arrays.copyOf(previous,previous.length-1));
            assert Arrays.equals(Files.readAllBytes(new File(dir,PlusPack.NAME).toPath()),previous);
            // Removing the optional OpenReflection tag produces an ordinary EI41
            // import without changing palette, selector or node values.
            byte[] regular=previous.clone();
            Arrays.fill(regular,24,32,(byte)0);
            Panel plain=PlusPack.install(dir,new ByteArrayInputStream(regular));
            assert plain.usesVerifiedGrid();
            assert !plain.contentIdentity().equals(previousIdentity);
            try{CameraLut.encode(new int[6]);throw new AssertionError("Invalid calibration exported");}
            catch(IllegalArgumentException expected){}
            assert CameraLut.filename(null,"skipper").equals("OpenReflection-Skipper-My Frame.bin");
            assert CameraLut.filename("Mørk / dag","ringlet").equals("OpenReflection-Ringlet-Mørk _ dag.bin");
            assert !CameraLut.filename("../test:","ringlet").contains("/");
            System.out.println("Camera LUT: legacy, Standard and Professional round trips, all nodes/selectors, diffusion, import validation and cache identity passed");
        }finally{PlusPack.remove(dir);Files.delete(dir.toPath());}
    }
}
