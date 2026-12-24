// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Spectral analogue of Skipper Balanced's flat-only jitter and compact
 * diffusion blend. The input RGB defines texture/edge confidence; all
 * color error and ink selection stay in Ideal's calibrated coordinates. */
final class IdealFlat {
    private IdealFlat(){}
    private static final float[] COMPACT={.5f,.25f,.25f,0};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static float flatAmount(int[] source,int i,int w,int h){
        int x=i%w,y=i/w,c=source[i],l=Quality.luma(c);
        if(x<5||x+5>=w||y<5||y+5>=h||l<=44||l>=236)return 0;
        int a=source[i-4],b=source[i+4],u=source[i-4*w],d=source[i+4*w];
        int span=Math.max(RegionalDetail.gap(a,b),RegionalDetail.gap(u,d));
        int center=Math.max(Math.max(RegionalDetail.gap(a,c),RegionalDetail.gap(b,c)),
            Math.max(RegionalDetail.gap(u,c),RegionalDetail.gap(d,c)));
        return ramp((11-span)/8f)*ramp((14-center)/9f)*ramp((l-44)/26f)*ramp((236-l)/25f);
    }
    static byte[] raster(int[] pixels,Panel ideal){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        // Source neighborhoods must remain unmodified as the packed output
        // is generated. This is independent of the mutable output palette.
        int[] source=pixels.clone();
        byte[] raw=new byte[pixels.length/2];
        float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=source[i],target=ideal.mapped(c),key=0;
                float flat=flatAmount(source,i,w,h);
                float jitter=(Regional.GrayNoise.at(x+17,y+31)-.5f)*4*flat;
                float blend=.5f*flat;
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(target>>(16-8*k)&255)+row[q+k]));
                    // The first affine component is the calibrated
                    // light/dark direction. Perturb only the selector, not
                    // the actual target or error in any spectral coordinate.
                    float j=k==0?jitter:0;
                    key=(key<<6)|(Render.clip((int)(rgb[k]+j))>>2);
                }
                int ink=ideal.choose(key);
                pixels[i]=Photo.palette[ink];
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=(1-blend)*fs[j+2]/16f+blend*COMPACT[j/3];
                    float[] dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+3*dx+k]+=(rgb[k]-palette[ink][k])*scale;
                }
            }
            float[] tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
        }
        return raw;
    }
}
