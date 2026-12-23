// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Source-referred deep navy and luminous cyan fractions, feathered into normal diffusion. */
final class NightRoomInk {
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    private static final float[] CYAN_LUMA=new float[256];
    static{
        for(int i=0;i<256;i++)CYAN_LUMA[i]=48+176*(float)Math.pow(i/255f,1.1f);
    }
    static void apply(int[] source,int[] pixels,byte[] raw,int w,int strength){
        if(strength<=0)return;
        int h=source.length/w,reach=Math.max(1,Math.round(w*4/1200f));
        float[] row=new float[(w+2)*6],next=new float[row.length],p=new float[6];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),base=Vision.ink(raw,i),q=(x+1)*6;
                float fade=ramp((b-r-4)/15f)*ramp((b-g-5)/17f)*ramp((105-l)/30f)*ramp((l-3)/12f)*strength/100f;
                float cyan=ramp((g-r-10)/20f)*ramp((b-r-18)/22f)*ramp((l-50)/30f)*ramp((215-l)/32f)*strength/100f;
                boolean cool=cyan>fade;if(cool)fade=cyan;
                if(fade<=.00001f)continue;
                float U=.8f*(r-g),V=.8f*(b-g);
                float bf=Math.max(0,V/40f),rf=Math.max(0,(U+24*bf)/112f);
                float sum=rf+bf;if(sum>1){rf/=sum;bf/=sum;sum=1;}
                // Limit luma in source shadows and give local relief room to
                // modulate the ink density rather than inserting white.
                float Y=.45f*Math.max(0,l-5);
                if(x>=reach&&x<w-reach&&y>=reach&&y<h-reach){
                    float local=(Quality.luma(source[i-reach])+Quality.luma(source[i+reach])+Quality.luma(source[i-reach*w])+Quality.luma(source[i+reach*w]))*.25f;
                    int gap=Math.max(Math.max(Math.abs(l-Quality.luma(source[i-reach])),Math.abs(l-Quality.luma(source[i+reach]))),Math.max(Math.abs(l-Quality.luma(source[i-reach*w])),Math.abs(l-Quality.luma(source[i+reach*w]))));
                    Y=Math.max(0,Y+Math.max(-8,Math.min(8,l-local))*ramp((30-gap)/18f));
                }
                float yy=(54*128+183*16+19*16)/256f*rf+(54*16+183*40+19*80)/256f*bf;
                float scale=Math.max(0,Math.min(1,Y/Math.max(.001f,yy)));rf*=scale;bf*=scale;sum=rf+bf;
                float white=0;
                if(cool){
                    float u=g-r,v=b-r,ratio=Math.max(0,48*v-8*u)/Math.max(1,64*u-24*v);
                    float blue=ratio/(1+ratio),green=1-blue;
                    float yc=((54*64+183*112+19*72)*green+(54*64+183*88+19*128)*blue)/256f;
                    float target=CYAN_LUMA[l],max=target>yc?(224-target)/(224-yc):(target-48)/(yc-48);
                    float f=Math.max(0,Math.min(1,max))*ramp((Math.max(u,v)-6)/35f);
                    rf=green*f;bf=blue*f;sum=f;white=Math.max(0,Math.min(1-f,(target-48-f*(yc-48))/176));
                }
                Arrays.fill(p,0);p[0]=(1-sum-white)*fade;p[1]=white*fade;p[cool?5:3]=rf*fade;p[4]=bf*fade;p[base]+=1-fade;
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
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
    }
    private NightRoomInk(){}
}
