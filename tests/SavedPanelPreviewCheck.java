// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;
import java.util.Random;

final class SavedPanelPreviewCheck {
    static void put(byte[] raw,int x,int y,int pigment){
        int i=y*Photo.W+x,pos=i/2,shift=(i&1)==0?4:0;
        raw[pos]=(byte)(((raw[pos]&255)&~(15<<shift))|(Photo.codes[pigment]<<shift));
    }
    static double linear(int channel){
        double v=channel/255.0;
        return v<=0.04045?v/12.92:Math.pow((v+0.055)/1.055,2.4);
    }
    static int gamma(double v){return (int)Math.round(255*(v<=0.0031308?12.92*v:1.055*Math.pow(v,1/2.4)-0.055));}
    static int reference(byte[] raw,int x,int y,int[] palette){
        double[] sum=new double[3];
        for(int dy=0;dy<4;dy++)for(int dx=0;dx<4;dx++){
            int i=(y*4+dy)*Photo.W+x*4+dx,code=(raw[i/2]>>>((i&1)==0?4:0))&15,k=0;
            while(Photo.codes[k]!=code)k++;
            for(int c=0;c<3;c++)sum[c]+=linear(palette[k]>>>(16-8*c)&255);
        }
        int rgb=0xff000000;
        for(int c=0;c<3;c++)rgb|=gamma(sum[c]/16)<<(16-8*c);
        return rgb;
    }
    // Independent fixed-point reference: sum each channel separately using
    // the original linear-light rounding, with no packed-channel arithmetic.
    static void exact(byte[] raw,int[] palette){
        int[][] linearRgb=new int[6][3];
        for(int k=0;k<6;k++)for(int c=0;c<3;c++)
            linearRgb[k][c]=(int)Math.round(65535*linear(palette[k]>>>(16-8*c)&255));
        int[] actual=SavedPanelPreview.thumbnail(raw,palette);
        for(int y=0;y<400;y++)for(int x=0;x<300;x++){
            int r=0,g=0,b=0;
            for(int dy=0;dy<4;dy++)for(int dx=0;dx<4;dx++){
                int i=(y*4+dy)*Photo.W+x*4+dx,code=(raw[i/2]>>>((i&1)==0?4:0))&15,k=0;
                while(Photo.codes[k]!=code)k++;
                r+=linearRgb[k][0];g+=linearRgb[k][1];b+=linearRgb[k][2];
            }
            int expected=0xff000000|gamma(((r+8)/16)/65535.0)<<16|
                gamma(((g+8)/16)/65535.0)<<8|gamma(((b+8)/16)/65535.0);
            assert actual[y*300+x]==expected:"Fixed-point thumbnail changed";
        }
    }
    public static void main(String[] args){
        byte[] raw=new byte[Photo.W*Photo.H/2];
        int[] palette=Studio.PAPER;
        for(int k=0;k<6;k++){
            Arrays.fill(raw,(byte)(Photo.codes[k]*17));
            int[] preview=SavedPanelPreview.thumbnail(raw,palette);
            assert preview.length==300*400;
            for(int c:preview)assert c==palette[k]:"Solid ink changed";
        }
        // A checkerboard has exactly the same reflected-light mixture in every
        // 4x4 cell; no aliasing into solid black/white or alternating stripes.
        for(int y=0;y<Photo.H;y++)for(int x=0;x<Photo.W;x++)put(raw,x,y,(x+y)&1);
        byte[] original=raw.clone();
        int[] check=SavedPanelPreview.thumbnail(raw,palette);
        int gray=reference(raw,0,0,palette);
        assert gray!=palette[0]&&gray!=palette[1];
        for(int c:check)assert c==gray;
        assert Arrays.equals(raw,original):"Thumbnail must not change transmitted bytes";
        // Arbitrary measured colours and non-uniform dot patterns must preserve
        // orientation and agree with the exact per-pixel linear-light reference.
        int[] measured={0xff1c2325,0xffe8e6dd,0xffe5bd50,0xffad4340,0xff344b79,0xff426a4d};
        Random random=new Random(913);
        for(int y=0;y<Photo.H;y++)for(int x=0;x<Photo.W;x++)put(raw,x,y,random.nextInt(6));
        original=raw.clone();
        int[] mixed=SavedPanelPreview.thumbnail(raw,measured);
        for(int n=0;n<200;n++){
            int x=random.nextInt(300),y=random.nextInt(400);
            int actual=mixed[y*300+x],expected=reference(raw,x,y,measured);
            for(int shift=0;shift<24;shift+=8)
                assert Math.abs((actual>>>shift&255)-(expected>>>shift&255))<=1;
        }
        exact(raw,palette);
        exact(raw,measured);
        // Exercise sums at the 20-bit lane limit and distinct channel extremes.
        exact(raw,new int[]{0xffffffff,0xffffffff,0xffffff00,0xff00ffff,0xffff00ff,0xffffffff});
        exact(raw,new int[]{0xffffffff,0xffffffff,0xffffffff,0xffffffff,0xffffffff,0xffffffff});
        assert Arrays.equals(raw,original);
        raw[0]=(byte)0xff;
        try{SavedPanelPreview.thumbnail(raw,palette);throw new AssertionError("Invalid pigment accepted");}
        catch(IllegalArgumentException expected){}
        System.out.println("Saved panel preview: accurate paper palette, checker-free area mixing, calibrated colours, safe wire bytes and invalid pigment rejection passed");
    }
}