// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.lang.ref.SoftReference;

/** Prepared-pixel statistics for the ten trial gates using the same interior grid. */
final class IdealSamples {
    int n,dark,deep,bright,neutral,muted,cyan,blue,gold,green,red,violet,rose,warm,cool,skin,warmDark;
    private static final ThreadLocal<SoftReference<IdealSamples>> last = new ThreadLocal<>();
    private final int[] samples;

    private IdealSamples(int[] samples){this.samples=samples;}

    static IdealSamples read(int[] pixels,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f));
        int cols=Math.max(0,(w-step-1)/step),rows=Math.max(0,(h-step-1)/step);
        SoftReference<IdealSamples> ref=last.get();
        IdealSamples prior=ref==null?null:ref.get();
        // Only the multiset of sampled colours matters. Compare every value,
        // including on nested trials where the parent can mutate its input.
        if(prior!=null && prior.n==cols*rows && prior.matches(pixels,w,h,step))return prior;
        int[] data=new int[cols*rows];
        for(int y=step,i=0;y<h-step;y+=step){
            FrameTools.checkpoint(y);
            for(int x=step;x<w-step;x+=step)data[i++]=pixels[y*w+x];
        }
        IdealSamples result=new IdealSamples(data);
        // Multiple colour predicates per sample. Respect the app's worker budget.
        RenderWorkers.ranges(data.length,3L*data.length,(start,end)->{
            IdealSamples part=new IdealSamples(data);
            part.count(start,end);
            synchronized(result){result.add(part);}
        });
        last.set(new SoftReference<>(result));
        return result;
    }

    private boolean matches(int[] p,int w,int h,int step){
        for(int y=step,i=0;y<h-step;y+=step){
            FrameTools.checkpoint(y);
            for(int x=step;x<w-step;x+=step)if(samples[i++]!=p[y*w+x])return false;
        }
        return true;
    }

    private void count(int start,int end){
        for(int i=start;i<end;i++){
            if((i&4095)==0)FrameTools.checkpoint(0);
            int c=samples[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
            int span=Cartoon.spread(r,g,b);
            n++;
            if(l<65)dark++;
            if(l<35)deep++;
            if(l>185)bright++;
            if(span<12)neutral++;
            if(span<38)muted++;
            if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(b-r>20&&b-g>12&&l>35)blue++;
            if(r-g>7&&g-b>17&&l>100)gold++;
            if(g-r>8&&g-b>12&&l>40)green++;
            if(r-g>32&&r-b>35&&l>48)red++;
            if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
            if(r-g>12&&b-g>4&&r>=b-10&&l>35&&l<235)rose++;
            if(l<108&&r-b>10&&g-b>3)warm++;
            if(l<100&&b-r>8&&b-g>3)cool++;
            if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            if(l<105&&r-b>9&&g-b>3)warmDark++;
        }
    }

    private void add(IdealSamples s){
        n+=s.n;dark+=s.dark;deep+=s.deep;bright+=s.bright;neutral+=s.neutral;
        muted+=s.muted;cyan+=s.cyan;blue+=s.blue;gold+=s.gold;green+=s.green;
        red+=s.red;violet+=s.violet;rose+=s.rose;warm+=s.warm;cool+=s.cool;
        skin+=s.skin;warmDark+=s.warmDark;
    }
}
