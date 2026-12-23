// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Map;
import java.util.Arrays;
import java.lang.ref.SoftReference;

/** Frame-space coordinates at 1200 by 1600. A brush uses the union of soft capsules. */
final class LocalEdits {
    private final Map<?,?> settings;
    LocalEdits(Map<?,?> settings){this.settings=settings;}
    int get(String key){Object n=settings.get("@"+key);return n instanceof Number?((Number)n).intValue():0;}
    static float falloff(float d,float softness){
        float t=Math.max(0,Math.min(1,(1-d)/softness));
        return t*t*(3-2*t);
    }
    // One mask per render cache. Geometry alone is the key: strength and
    // global image adjustments do not affect coverage. Soft ownership lets
    // memory pressure reclaim even a full-frame gradient.
    static final class MaskCache {
        private int[] key;
        private SoftReference<Mask> cached;
        Mask get(LocalEdits edit,int w,int h,int n){
            int[] next=new int[5+3*n];
            next[0]=w;next[1]=h;next[2]=edit.get("tool");
            next[3]=edit.get("radius");next[4]=edit.get("feather");
            for(int i=0;i<n;i++){
                next[5+3*i]=edit.get("x"+i);
                next[6+3*i]=edit.get("y"+i);
                next[7+3*i]=edit.get("break"+i);
            }
            Mask hit=cached==null?null:cached.get();
            if(hit!=null&&Arrays.equals(key,next))return hit;
            Mask mask=edit.buildMask(w,h,n);
            FrameTools.checkpoint(0);
            key=next;cached=new SoftReference<>(mask);
            return mask;
        }
        void clear(){key=null;cached=null;}
    }
    static final class Mask {
        final float[] values;
        final int left,top,right,bottom;
        Mask(float[] values,int left,int top,int right,int bottom){
            this.values=values;this.left=left;this.top=top;this.right=right;this.bottom=bottom;
        }
    }
    void apply(int[] pixels,int w){apply(pixels,w,null);}
    void apply(int[] pixels,int w,MaskCache cache){
        int n=Math.min(1024,get("count"));
        int bright=get("brightness"),contrast=get("contrast"),sat=get("saturation");
        if(n<1||bright==0&&contrast==0&&sat==0)return;
        Mask mask=cache==null?buildMask(w,pixels.length/w,n):cache.get(this,w,pixels.length/w,n);
        for(int y=mask.top;y<mask.bottom;y++){
            FrameTools.checkpoint(y);
            for(int x=mask.left;x<mask.right;x++){
                int i=y*w+x;float v=mask.values[i];
                if(v>0)pixels[i]=Render.adjust(pixels[i],100+Math.round(sat*v),100+Math.round(contrast*v),Math.round(bright*v));
            }
        }
    }
    private Mask buildMask(int w,int h,int n){
        int type=get("tool");
        int maskLeft=w,maskTop=h,maskRight=0,maskBottom=0;
        float factor=w/1200f,soft=Math.max(.01f,get("feather")/100f);
        float[] mask=new float[w*h];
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
            if(left>=right||top>=bottom)continue;
            maskLeft=Math.min(maskLeft,left);maskTop=Math.min(maskTop,top);
            maskRight=Math.max(maskRight,right);maskBottom=Math.max(maskBottom,bottom);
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
        return new Mask(mask,maskLeft,maskTop,maskRight,maskBottom);
    }

    // The proof has only six unique inks. Applying lighting once to the
    // palette avoids a full-frame colour pass and preserves exact rounding.
    static int[] lightPalette(int[] colors,int lamp){
        if(lamp==0)return colors;
        float r=1,g=1,b=1;
        if(lamp==1){g=.91f;b=.76f;}
        if(lamp==2){r=.87f;g=.95f;}
        if(lamp==3){r=.62f;g=.59f;b=.55f;}
        int[] lit=colors.clone();
        for(int i=0;i<lit.length;i++){
            int c=lit[i];
            lit[i]=Ultra.rgb(Math.round((c>>16&255)*r),Math.round((c>>8&255)*g),Math.round((c&255)*b));
        }
        return lit;
    }

    // Only the displayed copy passes through this function.
    static void simulate(int[] display,int w,int lamp,int distance){
        simulate(display,w,lamp,distance,false);
    }
    static void simulate(int[] display,int w,int lamp,int distance,boolean ringlet){
        simulate(display,w,lamp,distance,ringlet,null);
    }
    static void simulate(int[] display,int w,int lamp,int distance,boolean ringlet,java.util.function.IntFunction<int[]> scratch){
        float r=1,g=1,b=1;
        if(lamp==1){g=.91f;b=.76f;}
        if(lamp==2){r=.87f;g=.95f;}
        if(lamp==3){r=.62f;g=.59f;b=.55f;}
        if(lamp!=0)for(int i=0;i<display.length;i++){
            if((i&4095)==0)FrameTools.checkpoint(0);
            int c=display[i];
            display[i]=Ultra.rgb(Math.round((c>>16&255)*r),Math.round((c>>8&255)*g),Math.round((c&255)*b));
        }
        // Same pixel grid, smaller physical pixels at the same viewing distance.
        float density=ringlet?13.3f/10f:1f;
        int radius=Math.round((distance==1?1:distance==2?2:distance==3?4:0)*w/1200f*density);
        if(radius==0)return;
        int[] tmp=scratch==null?new int[display.length]:scratch.apply(display.length);
        TriangleBlur.apply(display,tmp,w,radius,1,8,false);
        TriangleBlur.apply(tmp,display,w,radius,w,8,false);
    }
}
