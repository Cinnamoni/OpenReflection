// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.*;

/** Paired sensitivity experiment. The three real dithers see identical crops.
 * This compares rank changes; no subjective preference is inferred. */
public final class AutoSceneBench {
    static int[] scene(int n,int w){
        int[] p=new int[w*(w*4/3)];
        for(int i=0;i<p.length;i++){
            int x=i%w*300/w,y=i/w*300/w;
            int c=RenderingBench.scene(n%7,x,y);
            int scale=45+(n/7)*5;
            p[i]=Ultra.rgb((c>>16&255)*scale/115,(c>>8&255)*scale/115,(c&255)*scale/115);
        }
        return p;
    }
    static int best(double[] scores){
        int id=0;
        for(int i=1;i<scores.length;i++)if(scores[i]>scores[id])id=i;
        return id;
    }
    public static void main(String[] args){
        int changed=0,common=0,baseline=0,updated=0;
        for(int n=0;n<100;n++){
            int[] src=scene(n,1200),small=scene(n,600);
            var memo=new AutoArtifacts.Prepared(src,1200,0,0,1200,1600);
            double[] old=new double[3],next=new double[3];
            final int[] penalties={8,5,4,5};
            for(int i=0;i<3;i++){
                int strength=i==1?82:100;
                byte[] draft=Regional.smart(small.clone(),strength,85,false,false,i==2);
                double score=ProofScore.autoMetrics(small,draft,Studio.PAPER,600,0,0,600,800,0,0,false)[0];
                byte[] raw=Regional.smart(src.clone(),strength,85,false,false,i==2);
                double[] metrics=AutoArtifacts.verify(src,raw,Studio.PAPER,1200,0,0,1200,1600,memo,true,true);
                double risk=0;
                for(int k=0;k<4;k++)risk+=metrics[k]*penalties[k];
                old[i]=Math.max(0,score-risk);
                next[i]=Math.max(0,.75*score+.25*metrics[4]-risk);
                if(!Double.isFinite(next[i]))throw new AssertionError();
            }
            int a=best(old),b=best(next);
            if(a!=b)changed++;
            if(a==0)baseline++;
            if(b==0)updated++;
            if(next[b]-next[0]<=.5)common++;
        }
        System.out.printf("100 synthetic scenes: rank changes=%d old baseline wins=%d new baseline wins=%d after tie guard=%d%n",changed,baseline,updated,common);
    }
}
