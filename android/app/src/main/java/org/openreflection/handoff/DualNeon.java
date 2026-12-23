// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;
import java.util.Comparator;
import java.util.concurrent.atomic.AtomicIntegerArray;

/** Dark cyan/magenta scenes need different pigment mixtures than ordinary
 * illustrations. Build a small perceptual mixture model from reference paper
 * inks, not an external LUT. Cache only quantized colours actually requested. */
final class DualNeon {
    private static final int[] CYAN={0,1,4,5}, MAGENTA={0,1,3,4};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[] source,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*3/1200f)),n=0,cyan=0,magenta=0,dark=0;
        for(int y=top;y<bottom;y+=step){
            FrameTools.checkpoint(y);
            for(int x=left;x<right;x+=step){
                int c=source[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255;n++;
                if(Math.min(g,b)-r>40&&Math.min(g,b)>95)cyan++;
                if(Math.min(r,b)-g>40&&Math.min(r,b)>95)magenta++;
                if(Quality.luma(c)<80)dark++;
            }
        }
        return n>0&&cyan*100L>=12L*n&&magenta*100L>=3L*n&&dark*100L>=30L*n;
    }
    static void tone(int[] p,int strength){
        for(int i=0;i<p.length;i++){
            if((i&4095)==0)FrameTools.checkpoint(0);
            int c=p[i],l=Quality.luma(c);
            float k=1-.32f*strength/100*ramp((65-l)/47f)*ramp((l-3)/9f);
            p[i]=Ultra.rgb(Math.round((c>>16&255)*k),Math.round((c>>8&255)*k),Math.round((c&255)*k));
        }
    }
    private static double linear(double c){c/=255;return c<=.04045?c/12.92:Math.pow((c+.055)/1.055,2.4);}
    private static double f(double x){return x>216./24389?Math.cbrt(x):x*841/108+4./29;}
    private static double[] lab(double r,double g,double b){
        r=linear(r);g=linear(g);b=linear(b);
        double x=f((.4124564*r+.3575761*g+.1804375*b)/.95047),
            y=f(.2126729*r+.7151522*g+.0721750*b),
            z=f((.0193339*r+.1191920*g+.9503041*b)/1.08883);
        return new double[]{116*y-16,500*(x-y),200*(y-z)};
    }
    private static double[] features(double[] lab,double variance,boolean source,double lo,double hi){
        double l=lab[0],a=lab[1],b=lab[2];
        if(source){l=lo+(hi-lo)*l/100;a*=.48;b*=.48;}
        double c=Math.max(4,Math.hypot(a,b));
        return new double[]{1.1*l,a,b,20*a/c,20*b/c,.6*variance};
    }
    private static final class Sample {
        final double[] v;final int counts;double[] bounds;
        Sample(double[] v,int counts){this.v=v;this.counts=counts;}
    }
    private static final class Best {double d=Double.POSITIVE_INFINITY;int counts;}
    private static final class Grid {
        final AtomicIntegerArray cache=new AtomicIntegerArray(1<<18);
        final Sample[] points=new Sample[6545];
        final double lo,hi;
        Grid(int[] ids){
            double[][] rgb=new double[4][3];double[] light=new double[4];
            for(int i=0;i<4;i++){
                int c=Studio.PAPER[ids[i]];rgb[i]=new double[]{c>>16&255,c>>8&255,c&255};
                light[i]=lab(rgb[i][0],rgb[i][1],rgb[i][2])[0];
            }
            lo=light[0];hi=light[1];int at=0;
            for(int a=0;a<=32;a++)for(int b=0;b<=32-a;b++)for(int c=0;c<=32-a-b;c++){
                int d=32-a-b-c;int[] n={a,b,c,d};
                double r=0,g=0,bl=0,mean=0,mean2=0;
                for(int j=0;j<4;j++){
                    r+=n[j]*rgb[j][0]/32;g+=n[j]*rgb[j][1]/32;bl+=n[j]*rgb[j][2]/32;
                    mean+=n[j]*light[j]/32;mean2+=n[j]*light[j]*light[j]/32;
                }
                points[at++]=new Sample(features(lab(r,g,bl),Math.sqrt(Math.max(0,mean2-mean*mean)),false,lo,hi),
                    a|(b<<6)|(c<<12)|(d<<18));
            }
            partition(0,points.length-1,0);
        }
        void partition(int l,int r,int depth){
            if(l>r)return;
            int axis=depth%6,mid=(l+r)>>>1;
            Arrays.sort(points,l,r+1,Comparator.comparingDouble((Sample s)->s.v[axis]).thenComparingInt(s->s.counts));
            partition(l,mid-1,depth+1);partition(mid+1,r,depth+1);
            if(r-l>=15){
                double[] box=new double[12];Arrays.fill(box,0,6,Double.POSITIVE_INFINITY);Arrays.fill(box,6,12,Double.NEGATIVE_INFINITY);
                for(int i=l;i<=r;i++)for(int j=0;j<6;j++){
                    box[j]=Math.min(box[j],points[i].v[j]);box[j+6]=Math.max(box[j+6],points[i].v[j]);
                }
                points[mid].bounds=box;
            }
        }
        void nearest(int l,int r,int depth,double[] v,Best best){
            if(l>r)return;
            int mid=(l+r)>>>1,axis=depth%6;Sample p=points[mid];double sum=0;
            if(p.bounds!=null){
                for(int j=0;j<6;j++){double e=v[j]<p.bounds[j]?p.bounds[j]-v[j]:v[j]>p.bounds[j+6]?v[j]-p.bounds[j+6]:0;sum+=e*e;}
                if(sum>best.d)return;
            }
            sum=0;for(int j=0;j<6;j++){double e=p.v[j]-v[j];sum+=e*e;}
            if(sum<best.d||(sum==best.d&&p.counts<best.counts)){best.d=sum;best.counts=p.counts;}
            double gap=v[axis]-p.v[axis];
            if(gap<=0){nearest(l,mid-1,depth+1,v,best);if(gap*gap<=best.d)nearest(mid+1,r,depth+1,v,best);}
            else{nearest(mid+1,r,depth+1,v,best);if(gap*gap<=best.d)nearest(l,mid-1,depth+1,v,best);}
        }
        int recipe(int key){
            int packed=cache.get(key);if(packed!=0)return packed;
            double[] target=features(lab((key>>12)*255/63,(key>>6&63)*255/63,(key&63)*255/63),0,true,lo,hi);
            Best best=new Best();nearest(0,points.length-1,0,target,best);
            cache.compareAndSet(key,0,best.counts);return best.counts;
        }
        int richCyanRecipe(int key){
            AtomicIntegerArray values=RichCyanCache.VALUES;
            int packed=values.get(key);if(packed!=0)return packed;
            double[] target=features(lab((key>>12)*255/63,(key>>6&63)*255/63,(key&63)*255/63),0,true,lo,hi);
            // Daylight cyan is less emissive than neon but needs stronger
            // source chroma than the default mixed-light cyan recipe.
            target[1]*=.85/.48;target[2]*=.85/.48;
            Best best=new Best();nearest(0,points.length-1,0,target,best);
            values.compareAndSet(key,0,best.counts);return best.counts;
        }
        int richMagentaRecipe(int key){
            AtomicIntegerArray values=RichMagentaCache.VALUES;
            int packed=values.get(key);if(packed!=0)return packed;
            double[] target=features(lab((key>>12)*255/63,(key>>6&63)*255/63,(key&63)*255/63),0,true,lo,hi);
            // Preserve more source chroma in emissive magenta, with the
            // same perceptual hue/variance metric and independent anchors.
            target[1]*=.72/.48;target[2]*=.72/.48;
            Best best=new Best();nearest(0,points.length-1,0,target,best);
            values.compareAndSet(key,0,best.counts);return best.counts;
        }

    }
    private static class CyanGrid {static final Grid GRID=new Grid(CYAN);}
    private static class MagentaGrid {static final Grid GRID=new Grid(MAGENTA);}
    private static class RichCyanCache {static final AtomicIntegerArray VALUES=new AtomicIntegerArray(1<<18);}
    private static class RichMagentaCache {static final AtomicIntegerArray VALUES=new AtomicIntegerArray(1<<18);}
    private static float mask(int c,boolean magenta){
        int r=c>>16&255,g=c>>8&255,b=c&255,lo=magenta?g:r,a=magenta?r:g;
        int min=Math.min(a,b),max=Math.max(a,b);
        return ramp((min-lo-15)/38f)*ramp((min-70)/45f)*ramp((max-100)/45f);
    }
    private static int hash(int x,int y,int k){int z=x*374761393+y*668265263+k*(int)2246822519L;z=(z^(z>>>13))*1274126177;return z^(z>>>16);}
    static void apply(int[] source,int[] pixels,byte[] raw,int w,int strength,Panel panel){
        apply(source,pixels,raw,w,strength,panel,false);
    }
    static void applyCyan(int[] source,int[] pixels,byte[] raw,int w,int strength,Panel panel){
        apply(source,pixels,raw,w,strength,panel,true);
    }
    static void applyRichCyan(int[] source,int[] pixels,byte[] raw,int w,int strength,Panel panel){
        apply(source,pixels,raw,w,strength,panel,true,false,true);
    }
    static void applyRichMagenta(int[] source,int[] pixels,byte[] raw,int w,int strength,Panel panel){
        apply(source,pixels,raw,w,strength,panel,false,true);
    }
    private static void apply(int[] source,int[] pixels,byte[] raw,int w,int strength,Panel panel,boolean cyanOnly){
        apply(source,pixels,raw,w,strength,panel,cyanOnly,false);
    }
    private static void apply(int[] source,int[] pixels,byte[] raw,int w,int strength,Panel panel,boolean cyanOnly,boolean rich){
        apply(source,pixels,raw,w,strength,panel,cyanOnly,rich,false);
    }
    private static void apply(int[] source,int[] pixels,byte[] raw,int w,int strength,Panel panel,boolean cyanOnly,boolean rich,boolean richCyan){
        int h=source.length/w;float[] row=new float[(w+2)*6],next=new float[row.length],p=new float[6];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,c=source[i],base=Vision.ink(raw,i),q=(x+1)*6;
                float cyan=rich?0:mask(c,false),magenta=cyanOnly?0:mask(c,true);
                // Never insert white into a deep magenta shadow.
                if(rich)magenta*=ramp((Quality.luma(c)-65)/28f);
                float fade=Math.max(cyan,magenta)*strength/100f;
                Arrays.fill(p,0);
                if(fade>0){
                    boolean mag=magenta>cyan;int[] ids=mag?MAGENTA:CYAN;
                    int key=Panel.index(panel.compensate(c));
                    int counts=rich?MagentaGrid.GRID.richMagentaRecipe(key):richCyan?CyanGrid.GRID.richCyanRecipe(key):(mag?MagentaGrid.GRID:CyanGrid.GRID).recipe(key);
                    for(int j=0;j<4;j++)p[ids[j]]=fade*(counts>>(j*6)&63)/32f;
                }
                p[base]+=1-fade;
                int win=base;float best=-100;
                for(int k=0;k<6;k++)if(p[k]>1e-6){
                    float score=p[k]+row[q+k]+.035f*((hash(x,y,k)&65535)/65536f-.5f);
                    if(score>best){best=score;win=k;}
                }
                for(int k=0;k<6;k++){
                    float e=Math.max(-1,Math.min(1,p[k]+row[q+k]-(win==k?1:0)));
                    if(x+dir>=0&&x+dir<w)row[q+dir*6+k]+=e*7f/16;
                    if(y+1<h){if(x-dir>=0&&x-dir<w)next[q-dir*6+k]+=e*3f/16;next[q+k]+=e*5f/16;if(x+dir>=0&&x+dir<w)next[q+dir*6+k]+=e/16;}
                }
                int shift=(1-i%2)*4;raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[win]<<shift));pixels[i]=Photo.palette[win];
            }
            float[] swap=row;row=next;next=swap;Arrays.fill(next,0);
        }
    }
}
