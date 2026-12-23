// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Feathered black/green fraction for genuinely deep, low-chroma green
 * shadows. Midtones, blue textiles, skin and saturated green retain the
 * calibrated diffuser. Preserve detail with source-dependent ink density.
 */
final class WarmSageDarkInk {
    private static final float DEPTH=.55f;
    private static float ramp(float v){float t=Math.max(0,Math.min(1,v));return t*t*(3-2*t);}
    static float mask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
        return ramp((g-r-1)/6f)*ramp((g-b-1)/6f)*ramp((65-l)/12f)*ramp((l-8)/16f)*ramp((48-span)/18f);
    }
    static void apply(int[] source,int[] pixels,byte[]raw,int w,int strength){
        if(strength<=0)return;
        int h=source.length/w;
        float[] row=new float[(w+2)*6],next=new float[row.length],p=new float[6];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),base=Vision.ink(raw,i),q=6*(x+1);
                float fade=mask(c)*strength/100f;if(fade<=.00001f)continue;
                float green=Math.max(0,Math.min((g-r)/48f,(l-18)*DEPTH/51f));
                Arrays.fill(p,0);p[0]=(1-green)*fade;p[5]=green*fade;p[base]+=1-fade;
                if(l<85&&p[1]>0){p[0]+=p[1];p[1]=0;}
                int win=base;float best=-100;
                for(int j=0;j<6;j++){
                    float score=p[j]+row[q+j]+.035f*(Regional.GrayNoise.at(x+13*j,y+17*j)-.5f);
                    if(p[j]>.00001f&&score>best){best=score;win=j;}
                }
                for(int j=0;j<6;j++){
                    float e=Math.max(-1,Math.min(1,p[j]+row[q+j]-(j==win?1:0)));
                    row[q+dir*6+j]+=e*7/16;next[q-dir*6+j]+=e*3/16;next[q+j]+=e*5/16;next[q+dir*6+j]+=e/16;
                }
                int shift=(1-i%2)*4;raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[win]<<shift));pixels[i]=Photo.palette[win];
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
    }
    static void guard(int[] source,int[] pixels,byte[]raw,int w){
        int h=source.length/w;
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            for(int x=0;x<w;x++){
                int i=y*w+x;if(Quality.luma(source[i])>=80||Vision.ink(raw,i)!=1)continue;
                int hi=0;
                for(int yy=Math.max(0,y-1);yy<=Math.min(h-1,y+1);yy++)
                    for(int xx=Math.max(0,x-1);xx<=Math.min(w-1,x+1);xx++)hi=Math.max(hi,Quality.luma(source[yy*w+xx]));
                if(hi>=105)continue;
                int shift=(1-i%2)*4;raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[0]<<shift));pixels[i]=Photo.palette[0];
            }
        }
    }
    private WarmSageDarkInk(){}
}
