// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;

/** Fit new eighth-step readings into the existing 51-entry panel model. */
final class CalibrationFit {
    static int strip(Finder.Map map,int[] pixels,int w,int h,int cell,int offset){
        float[] pt=new float[2];int r=0,g=0,b=0,n=0;
        for(int y=-4;y<=4;y++)for(int x=-63;x<=63;x++){
            map.project((108+180*(cell%6)+x)/1116.,(114+160*(cell/6)+offset+y)/1508.,pt,0);
            int u=Math.round(pt[0]),v=Math.round(pt[1]);
            if(u<0||v<0||u>=w||v>=h)return 0;
            int c=pixels[v*w+u];r+=c>>16&255;g+=c>>8&255;b+=c&255;n++;
        }
        return Ultra.rgb(r/n,g/n,b/n);
    }
    static int[] fit(Finder.Result f,int[] pixels,int w,int h){
        int[] p=f.colors.clone();
        if(f.page>=0)return p; // V2 already normalized using spatial references.
        if(p.length!=51)return balance(p);
        Finder.Map map=new Finder.Map(f.corners);
        int white=strip(map,pixels,w,h,52,0);
        int[] drift=new int[3];
        for(int k=0;k<3;k++)drift[k]=Ultra.ch(white,k*8)-Ultra.ch(p[1],k*8);
        for(int i=6;i<51;i++){
            int c=0xff000000;
            for(int k=0;k<3;k++)c|=Render.clip(Ultra.ch(p[i],8*k)-drift[k]*(i/6)/8)<<(8*k);
            p[i]=c;
        }
        for(int i=7;i<51;i+=3){
            for(int sign:new int[]{-1,1}){
                int sample=strip(map,pixels,w,h,i,sign*59);
                int anchor=p[sign<0?LabSheet.left[i]:LabSheet.right[i]];
                int dest=i+sign,c=0xff000000;
                boolean valid=sample!=0;
                for(int k=0;k<3;k++){
                    int s=k*8,base=Ultra.ch(p[dest],s);
                    int observed=Ultra.ch(sample,s)-drift[k]*(i/6)/8;
                    int delta=2*observed-Ultra.ch(anchor,s)-base;
                    if(Math.abs(delta)>44)valid=false;
                    c|=Render.clip(base+delta/4)<<s;
                }
                if(valid)p[dest]=c;
            }
        }
        return balance(p);
    }
    static int[] balance(int[] p){
        if(p.length<6)return p;
        int white=Quality.luma(p[1]);
        for(int s=0;s<=16;s+=8){
            double gain=Math.max(.8,Math.min(1.25,white/(double)Math.max(1,Ultra.ch(p[1],s))));
            for(int i=0;i<p.length;i++){
                int v=Render.clip((int)Math.round(Ultra.ch(p[i],s)*gain));
                p[i]=(p[i]&~(255<<s))|(v<<s);
            }
        }
        return p;
    }
}
