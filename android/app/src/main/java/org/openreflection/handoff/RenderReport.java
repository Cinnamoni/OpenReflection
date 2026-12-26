// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Preserve the nominal diagnostics and estimate local errors with the panel palette. */
final class RenderReport {
    final int[] heat=new int[300*400],counts=new int[6];
    int clippedBlack,clippedWhite,outside,changes;
    double mean;
    final int[] accuracy=new int[300*400],crop=new int[300*400],bands=new int[4];
    static final int[] colors={0xff23855e,0xffe9c43a,0xffed832e,0xffc42e46};
    static int band(double error){return error<.04?0:error<.08?1:error<.16?2:3;}
    RenderReport(int[] src,byte[] packed){this(src,packed,Photo.palette);}
    RenderReport(int[] src,byte[] packed,int[] palette){
        if(palette.length<6)throw new IllegalArgumentException("Missing pigments");
        for(int y=0;y<1600;y+=4)for(int x=0;x<1200;x+=4){
            int pr=0,pg=0,pb=0;
            int ar=0,ag=0,ab=0,r=0,g=0,b=0,warn=0,dark=0,bright=0;
            for(int j=0;j<4;j++)for(int k=0;k<4;k++){
                int i=(y+j)*1200+x+k,t=src[i],ink=Vision.ink(packed,i),c=Photo.palette[ink];
                int pigment=palette[ink];
                pr+=(pigment>>16)&255;pg+=(pigment>>8)&255;pb+=pigment&255;
                counts[ink]++;
                if(x+k>0&&ink!=Vision.ink(packed,i-1))changes++;
                if(y+j>0&&ink!=Vision.ink(packed,i-1200))changes++;
                int red=t>>16&255,green=t>>8&255,blue=t&255;
                if(Math.abs(red-green)+blue>255)warn++;
                if(Math.max(red,Math.max(green,blue))<=3)dark++;
                if(Math.min(red,Math.min(green,blue))>=252)bright++;
                ar+=red;ag+=green;ab+=blue;r+=c>>16&255;g+=c>>8&255;b+=c&255;
            }
            outside+=warn;clippedBlack+=dark;clippedWhite+=bright;
            int a=Ultra.rgb(ar/16,ag/16,ab/16),z=Ultra.rgb(r/16,g/16,b/16);
            double[] sourceLab=Colour.lab(a);
            mean+=Math.sqrt(Perceptual.distance(sourceLab,Colour.lab(z)));
            int prediction=Ultra.rgb(pr/16,pg/16,pb/16);
            int index=band(Math.sqrt(Perceptual.distance(sourceLab,Colour.lab(prediction))));
            crop[y/4*300+x/4]=a;
            bands[index]++;
            accuracy[y/4*300+x/4]=colors[index];
            int v=Quality.luma(z)/2;
            heat[y/4*300+x/4]=warn>=4?0xffff4bb9:bright>=8?0xffffff50:dark>=8?0xff389cff:Ultra.rgb(v,v,v);
        }
        mean/=heat.length;
    }
}
