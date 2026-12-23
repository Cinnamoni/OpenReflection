// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Independent red/blue/black ink fractions for dark burgundy.
 * A feathered source-hue and tone mask limits blue to the hue component
 * of wine fabrics without applying it to neutral shadow detail. */
final class AmberWineInk {
    private static float ramp(float v){float t=Math.max(0,Math.min(1,v));return t*t*(3-2*t);}
    static float mask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
        return ramp((r-g-15)/20f)*ramp((b-g-1)/9f)*ramp((l-10)/18f)*ramp((122-l)/27f);
    }
    static void apply(int[] source,int[] pixels,byte[]raw,int w,int strength,float mix){
        if(strength<=0||mix<=0)return;
        int h=source.length/w;
        float[] row=new float[(w+2)*6],next=new float[row.length],p=new float[6];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),base=Vision.ink(raw,i),q=6*(x+1);
                float fade=mask(c)*strength/100f*mix;
                fade*=.35f+.65f*ramp((l-35)/25f);
                if(fade<=.00001f)continue;
                // Encoded paper opponent vectors, bounded by source luma.
                // Keep the blue component small and preserve genuinely dark
                // velvet with a little of the existing calibrated diffuser.
                float blue=Math.min(.22f,Math.max(0,(b-g)/40f*.4f));
                float red=Math.max(0,Math.min(1,(r-g+24*blue)/112f));
                float sum=red+blue,cap=Math.max(0,Math.min(1,(l-20)/60f));
                if(sum>cap){red*=cap/sum;blue*=cap/sum;}
                Arrays.fill(p,0);p[0]=(1-red-blue)*fade;p[3]=red*fade;p[4]=blue*fade;p[base]+=1-fade;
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
    private AmberWineInk(){}
}
