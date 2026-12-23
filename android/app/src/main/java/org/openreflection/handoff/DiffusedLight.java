// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Preserve smooth, low-chroma light beams in predominantly dark scenes.
 * Work in the reference paper's ink coordinates, with no paper-white in
 * the recovered shadows. Local edge and chroma guards feather the effect. */
final class DiffusedLight {
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean matches(int[] source,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),total=0,dark=0,cool=0,deep=0,bright=0;
        for(int y=top;y<bottom;y+=step){
            FrameTools.checkpoint(y);
            for(int x=left;x<right;x+=step){
                int s=source[y*w+x],r=s>>16&255,g=s>>8&255,b=s&255,l=Quality.luma(s);
                int span=Cartoon.spread(r,g,b);
                total++;
                if(l<40)dark++;
                if(l>=7&&l<110&&span<=35&&g-r>=2&&b-r>=3)cool++;
                if(l>=7&&l<30&&span<15)deep++;
                if(l>=200)bright++;
            }
        }
        return total>0&&dark*100L>=50L*total&&cool*100L>=60L*total&&deep*100L>=30L*total&&bright*100L>=2L*total;
    }

    static void apply(int[] source,int[] pixels,byte[] raw,int w,int strength){
        int h=source.length/w,reach=Math.max(1,Math.round(w*3/1200f));
        float[] row=new float[6*(w+2)],next=new float[row.length],p=new float[6];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,s=source[i],r=s>>16&255,g=s>>8&255,b=s&255,l=Quality.luma(s);
                int spread=Cartoon.spread(r,g,b);
                float fade=ramp((l-2)/7f)*ramp((138-l)/26f)*ramp((43-spread)/17f)*ramp((Math.min(g,b)-r+5)/8f);
                if(x>=reach&&x<w-reach&&y>=reach&&y<h-reach){
                    int gap=Math.max(Math.max(Cartoon.distance(s,source[i-reach]),Cartoon.distance(s,source[i+reach])),
                            Math.max(Cartoon.distance(s,source[i-reach*w]),Cartoon.distance(s,source[i+reach*w])));
                    fade*=ramp((45-gap)/27f);
                }
                fade*=strength/100f;
                if(fade<=.0001f)continue;
                // A gentler source-referred tone response starts above panel
                // black and increases continuously instead of clipping at 23.
                float yTarget=.52f*Math.max(0,l-7);
                float U=(g-r)*.55f,V=(b-r)*.55f;
                // B (64,88,128) and G (64,112,72) versus K (48,48,48).
                // Solve their opponent differences, adding a neutral
                // mixture of R/G/B only for the remaining luminance.
                float blue=Math.max(0,(48*V-8*U)/2880f);
                float green=Math.max(0,(64*U-24*V)/2880f);
                float base=36.7f*blue+50.9f*green;
                float leftover=Math.max(0,yTarget-base);
                float neutral=Math.max(0,Math.min(1-blue-green,leftover/43f));
                float red=neutral*.24324f;blue+=neutral*.37838f;green+=neutral*.37838f;
                // Reduce any infeasible totals while preserving proportions.
                float sum=red+blue+green;
                if(sum>1){red/=sum;blue/=sum;green/=sum;sum=1;}
                Arrays.fill(p,0);p[0]=(1-sum)*fade;p[3]=red*fade;p[4]=blue*fade;p[5]=green*fade;
                p[Vision.ink(raw,i)]+=1-fade;
                int q=6*(x+1),win=0;float best=-100;
                for(int j=0;j<6;j++){
                    float v=p[j]+row[q+j]+.13f*(Regional.GrayNoise.at(x+13*j,y+17*j)-.5f);
                    if(p[j]>.00001f&&v>best){best=v;win=j;}
                }
                for(int j=0;j<6;j++){
                    float e=Math.max(-1,Math.min(1,p[j]+row[q+j]-(j==win?1:0)));
                    row[q+dir*6+j]+=e*7/16;next[q-dir*6+j]+=e*3/16;next[q+j]+=e*5/16;next[q+dir*6+j]+=e/16;
                }
                int shift=(1-i%2)*4;raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[win]<<shift));pixels[i]=Photo.palette[win];
            }
            float[] swap=row;row=next;next=swap;Arrays.fill(next,0);
        }
    }
    private DiffusedLight(){}
}
