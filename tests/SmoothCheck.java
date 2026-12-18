// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

class SmoothCheck {
    static final int W=120,H=160;
    public static void main(String[] args){
        for(boolean perceptual:new boolean[]{false,true}){
            int[] gradient=new int[W*H];
            java.util.Random noise=new java.util.Random(42);
            for(int i=0;i<gradient.length;i++){
                int x=i%W,v=175+x/2+noise.nextInt(13)-6;
                gradient[i]=x==W/2?0xff000000:0xff000000|((v+14)<<16)|(v<<8)|(v-10);
            }
            if(perceptual)Perceptual.raster(gradient,100,70,false);
            else Regional.raster(gradient,100,70,false);
            int dots=0;
            for(int i=0;i<gradient.length;i++){
                if(i%W==W/2)assert gradient[i]==0xff000000;
                else if(gradient[i]==0xff000000)dots++;
            }
            double err=0;
            for(int y=0;y<H-3;y++)for(int x=0;x<W-3;x++){
                if(x<=W/2&&x+3>=W/2)continue;
                int sum=0;
                for(int j=0;j<4;j++)for(int k=0;k<4;k++)sum+=Quality.luma(gradient[(y+j)*W+x+k]);
                err+=Math.pow(sum/16.-(177+x/2.),2);
            }
            assert Math.sqrt(err/((H-3)*(W-7)))<9.5;
            assert dots<1500;
            System.out.println("Gradient RMS "+Math.sqrt(err/((H-3)*(W-7))));
            System.out.println("Gradient black dots "+dots);
            double variance=0,bias=0;
            int flecks=0,windows=0;
            int[] colors={0xfffafafa,0xff090909,0xffffefec,0xfff8d4b8,0xffdaaadd,0xff8765c2,0xff949494,0xff6699c0};
            for(int color:colors){
                int[] p=new int[W*H];
                Arrays.fill(p,color);
                if(perceptual)Perceptual.raster(p,100,70,false);
                else Regional.raster(p,100,70,false);
                int target=SpectraRange.map(color);
                for(int c:p)if(Math.abs(Quality.luma(c)-Quality.luma(target))>180)flecks++;
                for(int shift=0;shift<24;shift+=8){
                    double mean=0;
                    for(int c:p)mean+=c>>shift&255;
                    mean/=p.length;
                    bias+=Math.abs(mean-(target>>shift&255));
                    for(int y=4;y<H-8;y++)for(int x=4;x<W-8;x++){
                        int sum=0;
                        for(int j=0;j<4;j++)for(int i=0;i<4;i++)
                            sum+=p[(y+j)*W+x+i]>>shift&255;
                        variance+=Math.pow(sum/16.-mean,2);
                        windows++;
                    }
                }
            }
            assert flecks<1100;
            assert Math.sqrt(variance/windows)<9.5;
            assert bias/(3*colors.length)<3.1;
            System.out.printf("perceptual=%s flecks=%d 4x4 RMS=%.2f mean error=%.2f%n",
                perceptual,flecks,Math.sqrt(variance/windows),bias/(3*colors.length));
        }
    }
}
