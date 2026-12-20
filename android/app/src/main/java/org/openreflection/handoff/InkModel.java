// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Targets are already table-mapped. Photo.palette is only the wire preview. */
final class InkModel {
    // Render workers may concurrently generate thumbnails for different tables.
    private static final ThreadLocal<Boolean> measured=new ThreadLocal<>();
    static boolean useDke(){return measured.get()==Boolean.TRUE;}
    static void select(boolean dke){if(dke)measured.set(true);else measured.remove();}
    static final int[] rgb=palette(Prism.base());
    static final int[] dke=palette(Dke133.TABLE);
    static int[] inks(){return useDke()?dke:rgb;}
    private static int[] palette(Panel panel){
        int[] rgb=new int[6];
        for(int i=0;i<6;i++)rgb[i]=Ultra.rgb(panel.component(i,0),panel.component(i,1),panel.component(i,2));
        return rgb;
    }

    // Bound perceptual matches by the same weighted residual the DKE
    // selector diffuses, especially near the dark green and blue anchors.
    static double residual(int c,int ink){
        int r=(c>>16&255)-(ink>>16&255),g=(c>>8&255)-(ink>>8&255),b=(c&255)-(ink&255);
        return (3*r*r+5*g*g+2*b*b)/650250.;
    }

    static int[] relative(int[] paper){
        int[] result=new int[6];
        for(int i=0;i<6;i++){
            int c=0xff000000;
            for(int shift=0;shift<=16;shift+=8){
                int black=paper[0]>>shift&255, range=(paper[1]>>shift&255)-black;
                if(range<40)return rgb;
                c|=Render.clip(((paper[i]>>shift&255)-black)*255/range)<<shift;
            }
            result[i]=c;
        }
        return result;
    }

    static int protect(int c,int[] adjusted,int ink){
        if(c==0xffff0000)return 3;
        if(c==0xff00ff00)return 5;
        if(c==0xff0000ff)return 4;
        if(c==0xffffff00)return 2;
        if(!SpectraRange.neutral(c))return ink;
        int l=Quality.luma(c);
        return SpectraRange.constrain(0xff000000|l*65793,adjusted,ink);
    }

    // Ordered screens cannot carry residuals. Measure Automatic's ink fractions
    // on uniform mapped patches once, then interpolate in RGB without dithering
    // the image twice. The immutable grid is shared by preview and transfer.
    private static class Grid {
        static final int N=17;
        static final short[] counts=build(Prism.base());
        static short[] build(Panel panel){
            short[] counts=new short[N*N*N*6];
            int[] patch=new int[256];
            for(int i=0;i<N*N*N;i++){
                int c=Ultra.rgb((i/N/N*255+8)/16,(i/N%N*255+8)/16,(i%N*255+8)/16);
                java.util.Arrays.fill(patch,c);
                byte[] raw=panel.uniformPatch(patch);
                for(int k=0;k<256;k++)counts[6*i+Vision.ink(raw,k)]++;
            }
            return counts;
        }
    }
    private static class Measured {static final short[] counts=Grid.build(Dke133.TABLE);}

    static void separate(int c,int[] weights){separate(c,weights,useDke());}
    private static void separate(int c,int[] weights,boolean measured){
        if(SpectraRange.neutral(c)){
            java.util.Arrays.fill(weights,0);
            weights[1]=Quality.luma(c);weights[0]=255-weights[1];
            return;
        }
        int r=(c>>16&255)*16,g=(c>>8&255)*16,b=(c&255)*16;
        int x=Math.min(15,r/255),y=Math.min(15,g/255),z=Math.min(15,b/255);
        int base=((x*17+y)*17+z)*6;
        int u=r-255*x,v=g-255*y,w=b-255*z;
        int a=17*17*6,d=17*6,e=6,t;
        // Order the fractional coordinates to find the enclosing tetrahedron.
        if(u<v){t=u;u=v;v=t;t=a;a=d;d=t;}
        if(v<w){t=v;v=w;w=t;t=d;d=e;e=t;}
        if(u<v){t=u;u=v;v=t;t=a;a=d;d=t;}
        short[] n=measured?Measured.counts:Grid.counts;
        int carry=128;
        for(int k=0;k<6;k++,base++){
            carry+=(255-u)*n[base]+(u-v)*n[base+a]+(v-w)*n[base+a+d]+w*n[base+a+d+e];
            weights[k]=carry>>8;
            carry&=255;
        }
    }
    static int pick(int c,int rank,int strength,int[] weights){
        return pick(c,rank,strength,weights,useDke());
    }
    static int pick(int c,int rank,int strength,int[] weights,boolean measured){
        separate(c,weights,measured);
        return Tetrahedral.ink(weights,rank,strength);
    }
}
