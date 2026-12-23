// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Source-referred opponent mixtures for luminous violet textiles and cyan trails. */
final class FestivalInk {
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    private static final float[] VIOLET_LUMA=new float[256],CYAN_LUMA=new float[256];
    static{
        for(int i=0;i<256;i++){
            VIOLET_LUMA[i]=48+176*(float)Math.pow(i/255f,1.15f);
            CYAN_LUMA[i]=48+176*(float)Math.pow(i/255f,1.2f);
        }
    }
    static void apply(int[] source,int[] pixels,byte[] raw,int w,int strength){
        apply(source,pixels,raw,w,strength,true);
    }
    static void apply(int[] source,int[] pixels,byte[] raw,int w,int strength,boolean includeCyan){
        if(strength<=0)return;
        int h=source.length/w;
        float[] row=new float[6*(w+2)],next=new float[row.length],p=new float[6];
        // Independent paper-preview anchors in encoded RGB. R/B and G/B
        // set the two opponent ratios; add K/W for source luminance.
        // A feathered local mask keeps warm skin and real highlights on
        // ordinary calibrated diffusion. The residual is in ink fractions.
        final float redY=(54*176+183*64+19*64)/256f;
        final float blueY=(54*64+183*88+19*128)/256f;
        final float greenY=(54*64+183*112+19*72)/256f;
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),base=Vision.ink(raw,i),q=6*(x+1);
                float u=r-g,v=b-g;
                float fade=ramp((u-5)/20f)*ramp((v-8)/20f)*ramp((245-l)/25f)*ramp((l-30)/30f)*strength/100f;
                float cyan=includeCyan?ramp((g-r-12)/22f)*ramp((b-r-16)/22f)*ramp((l-45)/30f)*ramp((250-l)/24f)*strength/100f:0;
                boolean cool=cyan>fade;
                if(cool)fade=cyan;
                if(fade<=.00001f)continue;
                float rr=Math.max(0,(40*u/Math.max(1,v)+24)/112f);
                float rf=rr/(1+rr),bf=1-rf,yc=redY*rf+blueY*bf;
                if(cool){
                    float a=g-r,bb=b-r;
                    float ratio=Math.max(0,48*bb-8*a)/Math.max(1,64*a-24*bb);
                    bf=ratio/(1+ratio);rf=1-bf;yc=greenY*rf+blueY*bf;
                    u=a;v=bb;
                }
                float target=cool?CYAN_LUMA[l]:VIOLET_LUMA[l];
                if(l<64)target=Math.min(yc,target);
                float max=target>yc?(224-target)/(224-yc):(target-48)/(yc-48);
                float f=Math.max(0,Math.min(1,max))*Math.min(1,ramp((Math.max(u,v)-6)/35f));
                float white=Math.max(0,Math.min(1-f,(target-48-f*(yc-48))/176));
                if(l<64)white=0;
                Arrays.fill(p,0);p[0]=(1-f-white)*fade;p[1]=white*fade;p[cool?5:3]=rf*f*fade;p[4]=bf*f*fade;
                p[base]+=1-fade;
                if(l<70&&p[1]>0){p[0]+=p[1];p[1]=0;}
                int win=base;float best=-100;
                for(int j=0;j<6;j++){
                    float score=p[j]+row[q+j]+.06f*(Regional.GrayNoise.at(x+13*j,y+17*j)-.5f);
                    if(p[j]>.00001f&&score>best){best=score;win=j;}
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
    private FestivalInk(){}
}
