// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Local cream background, without competing blue or black flecks. */
final class IvoryPaper {
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static void apply(int[] source,int[] pixels,byte[] raw,int w,int strength){
        if(strength<=0)return;
        int h=source.length/w;
        float[] row=new float[w+2],next=new float[w+2];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
                float fade=ramp((l-205)/25f)*ramp((r-b-4)/12f)*ramp((g-b-3)/12f)*ramp((26-r+g)/12f)*ramp((75-span)/25f)*strength/100f;
                if(fade<=.00001f)continue;
                float f=Math.max(0,Math.min(.55f,0.95f*(r-b)/160f));
                // Feather into the underlying rendering on colored edges.
                // Diffuse the yellow fraction itself in the ivory interior;
                // only yellow and paper are eligible in that interior.
                if(Regional.GrayNoise.at(x+23,y+37)>=fade)continue;
                float z=f+row[x+1];int ink=z>=.5f?2:1;float e=z-(ink==2?1:0);
                row[x+1+dir]+=e*7/16;next[x+1-dir]+=e*3/16;next[x+1]+=e*5/16;next[x+1+dir]+=e/16;
                int shift=(1-i%2)*4;raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[ink]<<shift));pixels[i]=Photo.palette[ink];
            }
            float[] tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
        }
    }
    private IvoryPaper(){}
}
