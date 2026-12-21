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
    // Independent, direct eight-corner reference. The grid is sampled at
    // floor(i*255/63), not uniformly at byte bins (i<<2).
    private static int lower(int value){
        int i=0;
        while(i<62&&(i+1)*255/63<=value)i++;
        return i;
    }
    static int reference(Panel panel,int c){
        int r=c>>16&255,g=c>>8&255,b=c&255;
        int x=lower(r),y=lower(g),z=lower(b);
        int dx=(x+1)*255/63-x*255/63,dy=(y+1)*255/63-y*255/63,dz=(z+1)*255/63-z*255/63;
        int rx=r-x*255/63,gy=g-y*255/63,bz=b-z*255/63;
        int red=0,green=0,blue=0,den=dx*dy*dz;
        for(int i=0;i<2;i++)for(int j=0;j<2;j++)for(int k=0;k<2;k++){
            int weight=(i==0?dx-rx:rx)*(j==0?dy-gy:gy)*(k==0?dz-bz:bz);
            int value=panel.node(((x+i)<<12)|((y+j)<<6)|(z+k));
            red+=weight*(value>>16&255);green+=weight*(value>>8&255);blue+=weight*(value&255);
        }
        return Ultra.rgb((red+den/2)/den,(green+den/2)/den,(blue+den/2)/den);
    }
    static int coordinate(int node){
        return Ultra.rgb((node>>12)*255/63,(node>>6&63)*255/63,(node&63)*255/63);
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
                assert header.getInt()==CameraLut.MAGIC&&header.getInt()==(CameraLut.GUARD|CameraLut.INTERPOLATE|CameraLut.EXACT);
                assert previous==null||!Arrays.equals(previous,bytes):"Different calibration must produce a different LUT";
                assert Arrays.equals(bytes,CameraLut.encode(p)):"Export must be deterministic";
                Panel restored=PlusPack.install(dir,new ByteArrayInputStream(bytes));
                assert restored.contentIdentity().equals(original.contentIdentity());
                assert previousIdentity==null||!previousIdentity.equals(restored.contentIdentity());
                assert !restored.usesVerifiedGrid();
                for(int i=0;i<6;i++)for(int k=0;k<3;k++)assert restored.component(i,k)==original.component(i,k);
                OpenInk fit=count==6?new OpenInk(p):null;
                PigmentModel model=fit==null?PigmentModel.of(p):null;
                Panel standard=Prism.base();
                for(int i=0;i<262144;i++){
                    int old=standard.node(i);
                    assert original.node(i)==(fit==null?model.coverageTarget(old):fit.target(old>>16&255,old>>8&255,old&255));
                    assert original.choose(i)==standard.choose(i);
                    assert original.mapped(coordinate(i))==original.node(i):"Exact grid node "+i;
                    assert restored.node(i)==original.node(i);
                    assert restored.choose(i)==original.choose(i);
                }
                Random random=new Random(712);
                int interpolated=0;
                for(int i=0;i<100000;i++){
                    int c=0xff000000|random.nextInt(1<<24);
                    int expected=reference(original,c);
                    assert original.mapped(c)==expected:"Trilinear RGB "+Integer.toHexString(c);
                    assert restored.mapped(c)==expected;
                    if(expected!=original.node(Panel.index(c)))interpolated++;
                }
                assert interpolated>50000:"Camera LUT still uses coarse sampling";
                for(int v=0;v<256;v++){
                    int c=Ultra.rgb(v,v,v);
                    assert original.mapped(c)==reference(original,c);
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
            // Older camera exports preserve their historical coarse sampling.
            byte[] legacy=previous.clone();
            ByteBuffer.wrap(legacy).order(ByteOrder.LITTLE_ENDIAN).putInt(28,CameraLut.GUARD);
            Panel old=PlusPack.install(dir,new ByteArrayInputStream(legacy));
            assert !old.usesVerifiedGrid()&&!old.contentIdentity().equals(previousIdentity);
            for(int c=0;c<0xffffff;c+=7919)
                assert old.mapped(c)==old.node(Panel.index(c));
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
            System.out.println("Camera LUT: exact eight-corner interpolation for 6/51/96 colours, every fitted node, selectors, legacy and new export round trips, diffusion and import validation passed");
        }finally{PlusPack.remove(dir);Files.delete(dir.toPath());}
    }
}
