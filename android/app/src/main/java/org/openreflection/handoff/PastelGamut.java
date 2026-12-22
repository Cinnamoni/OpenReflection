// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.*;
import java.util.concurrent.atomic.AtomicReferenceArray;

/** High-key, pale chromatic artwork: paper-first pigment mixtures with
 * edge-protected 2x2 fraction diffusion. No change to other Skipper modes.
 */
final class PastelGamut {
    static final int FIDELITY=122,BALANCE=123,SILK=124;
    static final String[] names={"Pastel Fidelity","Pastel Balance","Pastel Silk"};
    static boolean valid(int mode){return mode>=FIDELITY&&mode<=SILK;}
    static String name(int mode){return names[mode-FIDELITY];}
    private static double ramp(double x){return NeonGamut.ramp(x);}
    static double confidence(int[] source,int w){
        int h=source.length/w,step=Math.max(1,Math.round(w*4/1200f)),n=0,light=0,pastel=0;
        double[] v=new double[3];
        for(int y=0;y<h;y+=step){
            FrameTools.checkpoint(y);
            for(int x=0;x<w;x+=step){
                int c=source[y*w+x];if((c&0xffffff)==0xffffff)continue;n++;
                int r=c>>16&255,g=c>>8&255,b=c&255;
                NeonGamut.lab(NeonGamut.RGB[r],NeonGamut.RGB[g],NeonGamut.RGB[b],v);
                if(v[0]<=.65)continue;light++;
                if(b-g<=.018*255&&b-r<=.035*255)continue;
                double C=Math.hypot(v[1],v[2]);
                if(C>.022&&C<.17)pastel++;
            }
        }
        // High-key AND substantial light cool/pink chroma. This rejects
        // the dark neon, night, basket, charcoal and exact gray controls.
        return n==0?0:ramp((light/(double)n-.58)/.18)*ramp((pastel/(double)n-.25)/.30);
    }
    private static double mask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255;
        return ramp((Math.max(r,Math.max(g,b))/255.-.03)/.10)*
            ramp((.999-Math.min(r,Math.min(g,b))/255.)/.075);
    }
    private static final class Sample {
        final double[] point;final float[] weights;final int order;
        Sample(double[] p,float[] w,int order){point=p;weights=w;this.order=order;}
    }
    private static final class Best {double cost=Double.POSITIVE_INFINITY;Sample sample;}
    private static int compare(Sample a,Sample b,int depth,int dim){
        for(int d=0;d<=Math.min(depth,dim-1);d++){
            int axis=(depth-d)%dim,c=Double.compare(a.point[axis],b.point[axis]);if(c!=0)return c;
        }
        return Integer.compare(a.order,b.order);
    }
    private static void select(Sample[] a,int lo,int hi,int k,int depth,int dim){
        while(lo<hi){
            Sample pivot=a[(lo+hi)>>>1];int i=lo,j=hi;
            while(i<=j){
                while(compare(a[i],pivot,depth,dim)<0)i++;
                while(compare(a[j],pivot,depth,dim)>0)j--;
                if(i<=j){Sample tmp=a[i];a[i++]=a[j];a[j--]=tmp;}
            }
            if(k<=j)hi=j;else if(k>=i)lo=i;else return;
        }
    }
    private static void tree(Sample[] a,int lo,int hi,int depth,int dim){
        if(lo>=hi)return;
        int mid=(lo+hi)>>>1;
        if(depth==0)FrameTools.checkpoint(0);
        select(a,lo,hi,mid,depth,dim);
        tree(a,lo,mid-1,depth+1,dim);tree(a,mid+1,hi,depth+1,dim);
    }
    private static void nearest(Sample[] a,int lo,int hi,int depth,int dim,double[] q,Best best){
        if(lo>hi)return;
        int mid=(lo+hi)>>>1,axis=depth%dim;Sample s=a[mid];double d=0;
        for(int i=0;i<dim;i++){double e=q[i]-s.point[i];d+=e*e;}
        if(d<best.cost){best.cost=d;best.sample=s;}
        double gap=q[axis]-s.point[axis];
        if(gap<=0){nearest(a,lo,mid-1,depth+1,dim,q,best);if(gap*gap<=best.cost)nearest(a,mid+1,hi,depth+1,dim,q,best);}
        else{nearest(a,mid+1,hi,depth+1,dim,q,best);if(gap*gap<=best.cost)nearest(a,lo,mid-1,depth+1,dim,q,best);}
    }
    private static void feature(double[] v,double[] out){
        double c=Math.hypot(v[1],v[2]),w=.025*ramp((c-.015)/.035)/Math.max(c,1e-8);
        out[0]=v[0];out[1]=v[1];out[2]=v[2];out[3]=v[1]*w;out[4]=v[2]*w;
    }
    private static final class Recipe {
        final float[] fidelity,balance,silk;
        Recipe(float[] a,float[] b,float[] c){fidelity=a;balance=b;silk=c;}
        float[] at(int mode){return mode==FIDELITY?fidelity:mode==BALANCE?balance:silk;}
    }
    private static final class Model {
        final NeonGamut.Model core;
        final double[][] solidLab=new double[6][3];
        private volatile Sample[] nearestGrid,robustGrid;
        final AtomicReferenceArray<Recipe> cached=new AtomicReferenceArray<>(1<<18);
        Model(NeonGamut.Model core){
            this.core=core;
            for(int i=0;i<6;i++)NeonGamut.lab(core.inks[i][0],core.inks[i][1],core.inks[i][2],solidLab[i]);
        }
        private synchronized Sample[] grid(boolean robust){
            Sample[] ready=robust?robustGrid:nearestGrid;if(ready!=null)return ready;
            ArrayList<Sample> list=new ArrayList<>();
            double[] ga=new double[3],li=new double[3],fa=new double[5],fb=new double[5];
            for(int a=0;a<=20;a++){
                FrameTools.checkpoint(a);
                for(int b=0;b<=20-a;b++)for(int c=0;c<=20-a-b;c++)for(int d=0;d<=20-a-b-c;d++)
                    for(int e=0;e<=20-a-b-c-d;e++){
                        int f=20-a-b-c-d-e;
                        float[] w={a/20f,b/20f,c/20f,d/20f,e/20f,f/20f};
                        double[] v=new double[3];Arrays.fill(ga,0);Arrays.fill(li,0);
                        int[] counts={a,b,c,d,e,f};
                        for(int i=0;i<6;i++)for(int k=0;k<3;k++){
                            li[k]+=core.inks[i][k]*counts[i]/20;
                            if(robust)ga[k]+=(core.palette[3*i+k]/255.)*counts[i]/20;
                        }
                        NeonGamut.lab(li[0],li[1],li[2],v);
                        if(!robust){list.add(new Sample(v,w,list.size()));continue;}
                        double[] q=new double[3];NeonGamut.lab(NeonGamut.linear(ga[0]),NeonGamut.linear(ga[1]),NeonGamut.linear(ga[2]),q);
                        feature(v,fa);feature(q,fb);double[] point=new double[6];double d2=0;
                        for(int i=0;i<5;i++){point[i]=.8*fa[i]+.2*fb[i];double z=fa[i]-fb[i];d2+=z*z;}
                        point[5]=.4*Math.sqrt(d2);list.add(new Sample(point,w,list.size()));
                    }
            }
            Sample[] built=list.toArray(new Sample[0]);tree(built,0,built.length-1,0,robust?6:3);
            if(robust)robustGrid=built;else nearestGrid=built;return built;
        }
        /** Keep the same colour mean, selecting a lower-variance feasible
         * tetrahedron that discourages isolated dark ink in pale tones. */
        private float[] paper(float[] f,double sourceL){
            double[] t=new double[3],q=new double[3],cost=new double[6];
            for(int i=0;i<6;i++)for(int k=0;k<3;k++)t[k]+=core.inks[i][k]*f[i];
            NeonGamut.lab(t[0],t[1],t[2],q);
            for(int i=0;i<6;i++){
                double dy=q[0]-solidLab[i][0],a=q[1]-solidLab[i][1],b=q[2]-solidLab[i][2];
                double penalty=i==0?.28*ramp((sourceL-.50)/.33):
                    i==3?.035*ramp((sourceL-.63)/.25):
                    i==4||i==5?.025*ramp((sourceL-.63)/.25):0;
                cost[i]=dy*dy+.65*(a*a+b*b)+penalty;
            }
            float[] result=f.clone(),w=new float[6];double best=0;for(int i=0;i<6;i++)best+=cost[i]*result[i];
            for(NeonGamut.Tet tet:core.tets)if(tet.weights(t,w)){
                double s=0;for(int i=0;i<6;i++)s+=cost[i]*w[i];
                if(s<best-1e-8){best=s;System.arraycopy(w,0,result,0,6);}
            }
            return result;
        }
        Recipe recipe(int key,int mode){
            for(;;){
                Recipe old=cached.get(key);
                if(old!=null&&old.at(mode)!=null)return old;
                double[] q=new double[3];
                NeonGamut.lab(NeonGamut.linear(((key>>12)*4+1.5)/255),NeonGamut.linear(((key>>6&63)*4+1.5)/255),NeonGamut.linear(((key&63)*4+1.5)/255),q);
                float[] fidelity=old==null?null:old.fidelity,balance=old==null?null:old.balance,silk=old==null?null:old.silk;
                if(mode==FIDELITY)fidelity=paper(core.project(q,false),q[0]);
                else{
                    if(balance==null){
                        float[] same=core.project(q,true);Best close=new Best();Sample[] samples=grid(false);
                        nearest(samples,0,samples.length-1,0,3,q,close);
                        for(int i=0;i<6;i++)same[i]=.75f*same[i]+.25f*close.sample.weights[i];
                        balance=paper(same,q[0]);
                    }
                    if(mode==SILK){
                        double[] r=new double[6];feature(q,r);Best robust=new Best();Sample[] samples=grid(true);
                        nearest(samples,0,samples.length-1,0,6,r,robust);
                        silk=new float[6];for(int i=0;i<6;i++)silk[i]=.5f*(balance[i]+robust.sample.weights[i]);
                    }
                }
                Recipe v=new Recipe(fidelity,balance,silk);
                if(cached.compareAndSet(key,old,v))return v;
            }
        }

    }
    private static volatile Model cache;
    private static synchronized Model model(Panel panel){
        NeonGamut.Model core=NeonGamut.model(panel);
        if(cache==null||cache.core!=core)cache=new Model(core);
        return cache;
    }
    private static void probabilities(Model model,Panel panel,int c,int base,float power,int mode,float[] p,int off){
        float fade=(float)(mask(c)*power);Arrays.fill(p,off,off+6,0);
        if(fade>1e-6){
            int adjusted=panel.compensate(c),key=((adjusted>>18&63)<<12)|((adjusted>>10&63)<<6)|(adjusted>>2&63);
            float[] w=model.recipe(key,mode).at(mode);for(int j=0;j<6;j++)p[off+j]=fade*w[j];
        }
        p[off+base]+=1-fade;
    }
    private static int noise(int x,int y,int k){int z=x*374761393+y*668265263+k*(int)2246822519L;z=(z^(z>>>13))*1274126177;return z^(z>>>16);}
    private static int hash(int x){x=(x^(x>>>16))*0x7feb352d;x=(x^(x>>>15))*0x846ca68b;return x^(x>>>16);}
    private static void put(byte[] raw,int i,int ink){int sh=(1-i%2)*4;raw[i/2]=(byte)((raw[i/2]&~(15<<sh))|(Photo.codes[ink]<<sh));}
    private static void diffuse(float[] row,float[] next,int at,int dir,int x,int y,int w,int h,int j,float e){
        if(x+dir>=0&&x+dir<w)row[at+dir*6+j]+=e*7f/16;
        if(y+1<h){
            if(x-dir>=0&&x-dir<w)next[at-dir*6+j]+=e*3f/16;
            next[at+j]+=e*5f/16;
            if(x+dir>=0&&x+dir<w)next[at+dir*6+j]+=e/16;
        }
    }
    private static boolean permutation(int[] p,int n){
        int i=n-2;while(i>=0&&p[i]>=p[i+1])i--;if(i<0)return false;
        int j=n-1;while(p[j]<=p[i])j--;int t=p[i];p[i]=p[j];p[j]=t;
        for(int l=i+1,r=n-1;l<r;l++,r--){t=p[l];p[l]=p[r];p[r]=t;}return true;
    }
    /** Ordinary fraction FS supplies edge/glint pixels, then each flat 2x2
     * microtile chooses exact pigment counts and disperses them in the tile.
     * Compute fractions twice from the cache instead of allocating 46 MiB
     * of native-frame probabilities; residuals use only two scratch rows. */
    static void apply(int[] source,int[] pixels,byte[] raw,int w,Panel panel,int mode,int strength){
        double scene=confidence(source,w);if(scene==0||strength<=0)return;
        Model model=model(panel);if(!model.core.usable)return;
        int h=source.length/w;float power=(float)(scene*strength/100.);
        byte[] fs=raw.clone();
        float[] row=new float[(w+2)*6],next=new float[row.length],prob=new float[24];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,at=(x+1)*6,base=Vision.ink(raw,i);
                probabilities(model,panel,source[i],base,power,mode,prob,0);
                int win=base;float best=-100;
                for(int j=0;j<6;j++)if(prob[j]>=1e-6f){
                    float score=prob[j]+row[at+j]+.07f*((noise(x,y,j)&65535)/65536f-.5f);
                    if(score>best){best=score;win=j;}
                }
                put(fs,i,win);
                for(int j=0;j<6;j++){
                    float e=Math.max(-1,Math.min(1,prob[j]+row[at+j]-(j==win?1:0)));
                    diffuse(row,next,at,dir,x,y,w,h,j,e);
                }
            }
            float[] temp=row;row=next;next=temp;Arrays.fill(next,0);
        }
        int bw=(w+1)/2,bh=(h+1)/2;
        row=new float[(bw+2)*6];next=new float[row.length];byte[] placed=new byte[source.length];Arrays.fill(placed,(byte)127);
        float[] sum=new float[6],lo=new float[6],hi=new float[6];int[] ids=new int[4],counts=new int[6],perm=new int[4],selected=new int[4];
        for(int by=0;by<bh;by++){
            FrameTools.checkpoint(by);int dir=(by&1)==0?1:-1;
            for(int bx=dir>0?0:bw-1;bx>=0&&bx<bw;bx+=dir){
                int x0=bx*2,y0=by*2,at=(bx+1)*6,n=0;
                Arrays.fill(sum,0);Arrays.fill(lo,1);Arrays.fill(hi,0);Arrays.fill(counts,0);
                boolean protectedPixel=false;
                for(int y=y0;y<Math.min(h,y0+2);y++)for(int x=x0;x<Math.min(w,x0+2);x++){
                    int i=y*w+x,c=source[i];ids[n]=i;
                    int color=c&0xffffff;if(color==0||color==0xffffff)protectedPixel=true;
                    probabilities(model,panel,c,Vision.ink(raw,i),power,mode,prob,n*6);
                    for(int j=0;j<6;j++){float v=prob[n*6+j];sum[j]+=v;lo[j]=Math.min(lo[j],v);hi[j]=Math.max(hi[j],v);}
                    n++;
                }
                float variation=0;for(int j=0;j<6;j++)variation+=hi[j]-lo[j];
                if(protectedPixel||variation>.85f){
                    for(int j=0;j<n;j++){int ink=Vision.ink(fs,ids[j]);selected[j]=ink;counts[ink]++;}
                }else{
                    for(int q=0;q<n;q++){
                        int win=0;float best=-100;
                        for(int j=0;j<6;j++)if(sum[j]>=1e-5f){
                            float score=sum[j]+row[at+j]-counts[j]+.05f*((hash((bx+by*bw)*31+j*11+q*7)&65535)/65536f-.5f);
                            if(score>best){best=score;win=j;}
                        }
                        counts[win]++;
                    }
                    int index=0;for(int j=0;j<6;j++)for(int k=0;k<counts[j];k++)perm[index++]=j;
                    double best=-1e10;
                    do{
                        double score=0;
                        for(int j=0;j<n;j++){
                            int ink=perm[j],i=ids[j],x=i%w,y=i/w;
                            score+=prob[j*6+ink]+.031*((hash(i*31+ink*17)&65535)/65536.-.5);
                            if(ink!=1){
                                int left=x>0?(x>x0?perm[j-1]:placed[i-1]):127;
                                int up=y>0?(y>y0?perm[j-Math.min(2,w-x0)]:placed[i-w]):127;
                                if(left!=1&&left!=127)score-=.12;if(up!=1&&up!=127)score-=.12;
                                if(left==ink||up==ink)score-=.05;
                            }
                        }
                        if(score>best){best=score;System.arraycopy(perm,0,selected,0,n);}
                    }while(permutation(perm,n));
                }
                for(int j=0;j<n;j++){int i=ids[j],ink=selected[j];placed[i]=(byte)ink;put(raw,i,ink);pixels[i]=Photo.palette[ink];}
                for(int j=0;j<6;j++){
                    float e=Math.max(-n,Math.min(n,sum[j]+row[at+j]-counts[j]));
                    diffuse(row,next,at,dir,bx,by,bw,bh,j,e);
                }
            }
            float[] temp=row;row=next;next=temp;Arrays.fill(next,0);
        }
    }
    private PastelGamut(){}
}
