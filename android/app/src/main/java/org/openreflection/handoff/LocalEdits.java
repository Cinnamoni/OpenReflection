// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Map;

/** Frame-space coordinates at 1200 by 1600. A brush uses the union of soft capsules. */
final class LocalEdits {
    private final Map<?,?> settings;
    LocalEdits(Map<?,?> settings){this.settings=settings;}
    int get(String key){Object n=settings.get("@"+key);return n instanceof Number?((Number)n).intValue():0;}
    Map<String,Object> cacheKey(){
        Map<String,Object> key=new java.util.TreeMap<>();
        for(Map.Entry<?,?> entry:settings.entrySet())
            if(entry.getKey() instanceof String&&((String)entry.getKey()).startsWith("@"))
                key.put((String)entry.getKey(),entry.getValue());
        return key;
    }
    static float falloff(float d,float softness){
        float t=Math.max(0,Math.min(1,(1-d)/softness));
        return t*t*(3-2*t);
    }
    void apply(int[] pixels,int w){
        int n=Math.min(1024,get("count")),type=get("tool");
        int bright=get("brightness"),contrast=get("contrast"),sat=get("saturation");
        if(n<1||bright==0&&contrast==0&&sat==0)return;
        int h=pixels.length/w;
        float factor=w/1200f,soft=Math.max(.01f,get("feather")/100f);
        float[] mask=new float[pixels.length];
        int last=0;
        for(int k=0;k<n;k++){
            FrameTools.checkpoint(k);
            if(get("break"+k)!=0)last=k;
            float a=get("x"+last)*factor,b=get("y"+last)*factor;
            float x=get("x"+k)*factor,y=get("y"+k)*factor,dx=x-a,dy=y-b;
            last=k;
            float len=dx*dx+dy*dy;
            if(type!=0&&len<.01f)continue;
            float radius=type==0?Math.max(1,get("radius")*factor):(float)Math.sqrt(len);
            int left=type==1?0:Math.max(0,(int)(Math.min(a,x)-radius));
            int top=type==1?0:Math.max(0,(int)(Math.min(b,y)-radius));
            int right=type==1?w:Math.min(w,(int)(Math.max(a,x)+radius+1));
            int bottom=type==1?h:Math.min(h,(int)(Math.max(b,y)+radius+1));
            for(int j=top;j<bottom;j++){
                FrameTools.checkpoint(j);
                for(int i=left;i<right;i++){
                    float u=i+.5f-a,v=j+.5f-b,t=len==0?0:(u*dx+v*dy)/len;
                    if(type==0){t=Math.max(0,Math.min(1,t));u-=t*dx;v-=t*dy;}
                    float d=type==1?t:(float)Math.sqrt(u*u+v*v)/radius;
                    mask[j*w+i]=Math.max(mask[j*w+i],falloff(d,soft));
                }
            }
        }
        for(int i=0;i<mask.length;i++)if(mask[i]>0){
            float v=mask[i];
            pixels[i]=Render.adjust(pixels[i],100+Math.round(sat*v),100+Math.round(contrast*v),Math.round(bright*v));
        }
    }

    // Only the displayed copy passes through this function.
    static void simulate(int[] display,int w,int lamp,int distance){
        simulate(display,w,lamp,distance,false);
    }
    static void simulate(int[] display,int w,int lamp,int distance,boolean ringlet){
        float r=1,g=1,b=1;
        if(lamp==1){g=.91f;b=.76f;}
        if(lamp==2){r=.87f;g=.95f;}
        if(lamp==3){r=.62f;g=.59f;b=.55f;}
        if(lamp!=0)for(int i=0;i<display.length;i++){
            int c=display[i];
            display[i]=Ultra.rgb(Math.round((c>>16&255)*r),Math.round((c>>8&255)*g),Math.round((c&255)*b));
        }
        // Same pixel grid, smaller physical pixels at the same viewing distance.
        float density=ringlet?13.3f/10f:1f;
        int radius=Math.round((distance==1?1:distance==2?2:distance==3?4:0)*w/1200f*density);
        if(radius==0)return;
        int[] tmp=new int[display.length];
        for(int pass=0;pass<2;pass++){
            int step=pass==0?1:w,limit=pass==0?w:display.length/w;
            int[] from=pass==0?display:tmp,to=pass==0?tmp:display;
            for(int i=0;i<display.length;i++){
                int pos=i/step%limit,sum=0,sr=0,sg=0,sb=0;
                for(int k=Math.max(-pos,-radius);k<=Math.min(radius,limit-pos-1);k++){
                    int c=from[i+k*step],weight=radius+1-Math.abs(k);
                    sr+=(c>>16&255)*weight;sg+=(c>>8&255)*weight;sb+=(c&255)*weight;sum+=weight;
                }
                to[i]=Ultra.rgb(sr/sum,sg/sum,sb/sum);
            }
        }
    }
}
