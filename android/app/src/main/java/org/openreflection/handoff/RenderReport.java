// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Diagnostic estimates use the nominal pigment palette, never the proof lighting. */
final class RenderReport {
    final int[] heat=new int[300*400],counts=new int[6];
    int clippedBlack,clippedWhite,outside,changes;
    double mean;
    RenderReport(int[] src,byte[] packed){
        for(int y=0;y<1600;y+=4)for(int x=0;x<1200;x+=4){
            int ar=0,ag=0,ab=0,r=0,g=0,b=0,warn=0,dark=0,bright=0;
            for(int j=0;j<4;j++)for(int k=0;k<4;k++){
                int i=(y+j)*1200+x+k,t=src[i],ink=Vision.ink(packed,i),c=Photo.palette[ink];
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
            mean+=Math.sqrt(Perceptual.distance(Colour.lab(a),Colour.lab(z)));
            int v=Quality.luma(z)/2;
            heat[y/4*300+x/4]=warn>=4?0xffff4bb9:bright>=8?0xffffff50:dark>=8?0xff389cff:Ultra.rgb(v,v,v);
        }
        mean/=heat.length;
    }
}
