// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class VisionCheck {
    public static void main(String[] args){
        int[] measured=Arrays.copyOf(Studio.PAPER,51);
        for(int k=6;k<51;k++){
            int a=LabSheet.left[k],b=LabSheet.right[k],t=LabSheet.amount[k]*2;
            measured[k]=0xff000000;
            for(int shift=0;shift<=16;shift+=8)
                measured[k]|=LabSheet.mix(Studio.PAPER,a,b,b,8-t,t,0,shift)<<shift;
        }
        Vision ref=new Vision(1,measured,600);
        measured[7]=0xff606060;
        assert new Vision(1,measured,600).grain[0][1]!=ref.grain[0][1];
        int w=600,h=800;
        int[] target=new int[w*h];
        for(int i=0;i<target.length;i++){
            int x=i%w,y=i/w;
            target[i]=x==300?0xff000000:x<300?Ultra.rgb(190+x/6,120+y/12,183):
                Ultra.rgb(100+y/10,65+x/10,205);
        }
        byte[] first=null;
        for(int d=0;d<4;d++){
            int[] p=target.clone();
            byte[] raw=Perceptual.raster(p,100,85,false,d,measured);
            if(first==null)first=raw;
            else assert !Arrays.equals(first,raw);
            for(int i=0;i<p.length;i++){
                assert p[i]==Photo.palette[Vision.ink(raw,i)];
                if(i%w==300)assert p[i]==0xff000000;
            }
        }
        assert Arrays.equals(first,Perceptual.raster(target.clone(),100,85,false,0,measured));
        for(byte b:Perceptual.raster(target.clone(),100,85,true,1,measured))assert (b&0xee)==0;
        int[] page=new int[1200*1600];
        Arrays.fill(page,0xfff8d4b8);
        int[] before=page.clone();
        byte[] seed=Regional.seed(before,100,85,false);
        byte[] raw=Perceptual.raster(page,100,85,false);
        assert !Arrays.equals(seed,raw);
        int[] counts=new int[6];
        for(int i=0;i<page.length;i++){
            assert page[i]==Photo.palette[Vision.ink(raw,i)];
            counts[Vision.ink(seed,i)]++;
            counts[Vision.ink(raw,i)]--;
        }
        for(int c:counts)assert c==0;
        System.out.println("Viewing distances, measured grain, line protection, mono and full-size pigment conservation passed");
    }
}
