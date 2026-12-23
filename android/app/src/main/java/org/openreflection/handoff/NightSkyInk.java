// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Source-referred blue/green fractions for cool starry landscapes.
 * Preserve the dark floor, fine cloud texture and genuine glints, rather
 * than using a broad ordered green screen on smooth cyan gradients.
 */
final class NightSkyInk {
    private static final float[] TARGET_LUMA=new float[256];
    static{
        for(int i=0;i<256;i++)TARGET_LUMA[i]=48+176*(float)Math.pow(i/255f,1.2f);
    }
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static void apply(int[] source,int[] pixels,byte[]raw,int w,int strength){
        if(strength<=0)return;
        int h=source.length/w;
        float[] row=new float[6*(w+2)],next=new float[row.length],p=new float[6];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),base=Vision.ink(raw,i),q=6*(x+1);
                float u=Math.max(0,g-r),v=Math.max(0,b-r),sat=ramp((Math.max(u,v)-3)/20f);
                float fade=ramp((g-r+2)/8f)*ramp((b-r+2)/8f)*(1-ramp((l-230)/20f))*strength/100f;
                if(fade<=.00001f)continue;
                float ratio=Math.max(0,48*v-8*u)/Math.max(1,64*u-24*v),blue=ratio/(1+ratio),green=1-blue;
                float yc=((54*64+183*112+19*72)*green+(54*64+183*88+19*128)*blue)/256f;
                float target=TARGET_LUMA[l];
                float max=target>yc?(224-target)/(224-yc):(target-48)/(yc-48);
                float f=Math.max(0,Math.min(1,max))*Math.min(1,sat);
                float white=Math.max(0,Math.min(1-f,(target-48-f*(yc-48))/176));
                // Don't add paper-white to genuinely dark regions; retain low-contrast cloud detail via colored ink.
                if(l<80)white=0;
                Arrays.fill(p,0);p[0]=(1-f-white)*fade;p[1]=white*fade;p[4]=blue*f*fade;p[5]=green*f*fade;p[base]+=1-fade;
                if(l<80&&p[1]>0){p[0]+=p[1];p[1]=0;}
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
    private NightSkyInk(){}
}
