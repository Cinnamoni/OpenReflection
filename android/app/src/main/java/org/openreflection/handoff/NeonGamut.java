// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.*;
import java.util.concurrent.atomic.AtomicReferenceArray;

/** Source-hue gamut projection followed by calibrated pigment-fraction diffusion.
 * Reflectance mixtures are approximated in linear RGB, not emissive screen RGB.
 * An opt-in scene gate protects ordinary Skipper hybrid rendering.
 */
final class NeonGamut {
    static final int FIDELITY=119,BALANCE=120,POP=121;
    static final String[] names={"Violet Fidelity","Neon Balance","Neon Pop"};
    static boolean valid(int mode){return mode>=FIDELITY&&mode<=POP;}
    static String name(int mode){return names[mode-FIDELITY];}
    private static double clamp(double x){return Math.max(0,Math.min(1,x));}
    static double ramp(double x){double t=clamp(x);return t*t*(3-2*t);}
    static double linear(double x){return x<=.04045?x/12.92:Math.pow((x+.055)/1.055,2.4);}
    static final double[] RGB=new double[256];
    static {for(int i=0;i<256;i++)RGB[i]=linear(i/255.);}
    static void lab(double r,double g,double b,double[] o){
        double l=Math.cbrt(.4122214708*r+.5363325363*g+.0514459929*b);
        double m=Math.cbrt(.2119034982*r+.6806995451*g+.1073969566*b);
        double s=Math.cbrt(.0883024619*r+.2817188376*g+.6299787005*b);
        o[0]=.2104542553*l+.7936177850*m-.0040720468*s;
        o[1]=1.9779984951*l-2.4285922050*m+.4505937099*s;
        o[2]=.0259040371*l+.7827717662*m-.8086757660*s;
    }
    static void rgb(double L,double A,double B,double[] o){
        double l=L+.3963377774*A+.2158037573*B,m=L-.1055613458*A-.0638541728*B,s=L-.0894841775*A-1.2914855480*B;
        l=l*l*l;m=m*m*m;s=s*s*s;
        o[0]=4.0767416621*l-3.3077115913*m+.2309699292*s;
        o[1]=-1.2684380046*l+2.6097574011*m-.3413193965*s;
        o[2]=-.0041960863*l-.7034186147*m+1.7076147010*s;
    }
    private static double mask(int c,double[] scratch){
        int r=c>>16&255,g=c>>8&255,b=c&255,hi=Math.max(r,Math.max(g,b)),lo=Math.min(r,Math.min(g,b));
        double blue=(b-g)/255.;
        if(blue<=.015||hi<=25||lo>=253)return 0;
        lab(RGB[r],RGB[g],RGB[b],scratch);
        double C=Math.hypot(scratch[1],scratch[2]);
        return ramp((blue-.015)/.105)*ramp((C-.035)/.09)*
            ramp((hi/255.-.10)/.16)*ramp((.99-lo/255.)/.12);
    }
    /** The stress-test image has 73% strongly chromatic purple/magenta;
     * ordinary warm, charcoal and cool-night examples have under 3%.
     */
    static double confidence(int[] source,int w){
        int h=source.length/w,step=Math.max(1,Math.round(w*4/1200f)),n=0,hits=0;
        double[] v=new double[3];
        for(int y=0;y<h;y+=step){
            FrameTools.checkpoint(y);
            for(int x=0;x<w;x+=step){
                int c=source[y*w+x];if((c&0xffffff)==0xffffff)continue;n++;
                int r=c>>16&255,g=c>>8&255,b=c&255;
                if(b-g<=.09*255||r-g<=.065*255)continue;
                lab(RGB[r],RGB[g],RGB[b],v);
                if(Math.hypot(v[1],v[2])>.10)hits++;
            }
        }
        return n==0?0:ramp((hits/(double)n-.10)/.20);
    }
    private static final class Plane {
        final double x,y,z,d;
        Plane(double a,double b,double c,double d){x=a;y=b;z=c;this.d=d;}
        double at(double[] a){return x*a[0]+y*a[1]+z*a[2]+d;}
    }
    static final class Tet {
        final int[] ids;final double[][] inv;final double[] origin;
        Tet(int[] ids,double[][] p){
            this.ids=ids;origin=p[ids[3]];
            double[][] m=new double[3][3];
            for(int r=0;r<3;r++)for(int c=0;c<3;c++)m[r][c]=p[ids[c]][r]-origin[r];
            double d=m[0][0]*(m[1][1]*m[2][2]-m[1][2]*m[2][1])-m[0][1]*(m[1][0]*m[2][2]-m[1][2]*m[2][0])+m[0][2]*(m[1][0]*m[2][1]-m[1][1]*m[2][0]);
            if(Math.abs(d)<1e-10){inv=null;return;}
            inv=new double[][]{
                {(m[1][1]*m[2][2]-m[1][2]*m[2][1])/d,(m[0][2]*m[2][1]-m[0][1]*m[2][2])/d,(m[0][1]*m[1][2]-m[0][2]*m[1][1])/d},
                {(m[1][2]*m[2][0]-m[1][0]*m[2][2])/d,(m[0][0]*m[2][2]-m[0][2]*m[2][0])/d,(m[0][2]*m[1][0]-m[0][0]*m[1][2])/d},
                {(m[1][0]*m[2][1]-m[1][1]*m[2][0])/d,(m[0][1]*m[2][0]-m[0][0]*m[2][1])/d,(m[0][0]*m[1][1]-m[0][1]*m[1][0])/d}};
        }
        boolean weights(double[] c,float[] out){
            if(inv==null)return false;
            double x=c[0]-origin[0],y=c[1]-origin[1],z=c[2]-origin[2];
            double a=inv[0][0]*x+inv[0][1]*y+inv[0][2]*z,b=inv[1][0]*x+inv[1][1]*y+inv[1][2]*z,
                q=inv[2][0]*x+inv[2][1]*y+inv[2][2]*z,d=1-a-b-q;
            if(Math.min(Math.min(a,b),Math.min(q,d))< -1e-6)return false;
            a=Math.max(0,a);b=Math.max(0,b);q=Math.max(0,q);d=Math.max(0,d);
            double norm=a+b+q+d;
            Arrays.fill(out,0);out[ids[0]]=(float)(a/norm);out[ids[1]]=(float)(b/norm);
            out[ids[2]]=(float)(q/norm);out[ids[3]]=(float)(d/norm);return true;
        }
    }
    private static final class Sample {
        final double[] v;final float[] f;final int order;double[] bounds;
        Sample(double[] v,float[] f,int order){this.v=v;this.f=f;this.order=order;}
    }
    private static final class Best {double distance=Double.POSITIVE_INFINITY;Sample sample;}
    /** Median kd-tree on the same 1/60 K/W/R/B mixture grid used by the lab. */
    // Stable recursive sort ties were ordered by earlier ancestor axes,
    // then insertion order. Make those keys explicit and select only
    // the median, producing the identical kd-tree without sorting every level.
    private static int compare(Sample a,Sample b,int depth){
        for(int d=0;d<=Math.min(depth,2);d++){
            int axis=(depth-d)%3,c=Double.compare(a.v[axis],b.v[axis]);if(c!=0)return c;
        }
        return Integer.compare(a.order,b.order);
    }
    private static void select(Sample[] p,int l,int r,int k,int depth){
        while(l<r){
            Sample pivot=p[(l+r)>>>1];int i=l,j=r;
            while(i<=j){
                while(compare(p[i],pivot,depth)<0)i++;
                while(compare(p[j],pivot,depth)>0)j--;
                if(i<=j){Sample t=p[i];p[i++]=p[j];p[j--]=t;}
            }
            if(k<=j)r=j;else if(k>=i)l=i;else return;
        }
    }
    private static void partition(Sample[] p,int l,int r,int depth){
        if(l>=r)return;
        FrameTools.checkpoint(depth==0?0:depth);
        int mid=(l+r)>>>1;select(p,l,r,mid,depth);
        partition(p,l,mid-1,depth+1);partition(p,mid+1,r,depth+1);
        // Prune out-of-gamut queries using subtree bounds. Coarse nodes
        // only keep boxes, limiting memory and preserving tie order.
        if(r-l>=31){
            double[] box={Double.POSITIVE_INFINITY,Double.POSITIVE_INFINITY,Double.POSITIVE_INFINITY,
                Double.NEGATIVE_INFINITY,Double.NEGATIVE_INFINITY,Double.NEGATIVE_INFINITY};
            for(int i=l;i<=r;i++)for(int k=0;k<3;k++){box[k]=Math.min(box[k],p[i].v[k]);box[k+3]=Math.max(box[k+3],p[i].v[k]);}
            p[mid].bounds=box;
        }
    }
    private static void nearest(Sample[] s,int l,int r,int depth,double[] v,Best best){
        if(l>r)return;
        int mid=(l+r)>>>1,axis=depth%3;Sample p=s[mid];
        if(p.bounds!=null){
            double d=0;for(int k=0;k<3;k++){double e=v[k]<p.bounds[k]?p.bounds[k]-v[k]:v[k]>p.bounds[k+3]?v[k]-p.bounds[k+3]:0;d+=e*e;}
            if(d>best.distance+1e-15)return;
        }
        double a=p.v[0]-v[0],b=p.v[1]-v[1],c=p.v[2]-v[2],sq=a*a+b*b+c*c;
        if(sq<best.distance){best.distance=sq;best.sample=p;}
        double gap=v[axis]-p.v[axis];
        if(gap<=0){nearest(s,l,mid-1,depth+1,v,best);if(gap*gap<=best.distance)nearest(s,mid+1,r,depth+1,v,best);}
        else{nearest(s,mid+1,r,depth+1,v,best);if(gap*gap<=best.distance)nearest(s,l,mid-1,depth+1,v,best);}
    }
    private static final class Recipe {
        final float[] hue,near;Recipe(float[] h,float[] n){hue=h;near=n;}
    }
    static final class Model {
        final int[] palette;final double[][] inks=new double[6][3];
        final List<Plane> planes=new ArrayList<>();final List<Tet> tets=new ArrayList<>();
        final AtomicReferenceArray<float[]> cusp=new AtomicReferenceArray<>(360);final double[] centre=new double[3];
        final AtomicReferenceArray<Recipe> recipes=new AtomicReferenceArray<>(1<<18);
        private volatile Sample[] grid;final boolean usable;
        Model(int[] palette){
            this.palette=palette;
            for(int i=0;i<6;i++)for(int c=0;c<3;c++){inks[i][c]=RGB[palette[3*i+c]];centre[c]+=inks[i][c]/6;}
            for(int i=0;i<6;i++)for(int j=i+1;j<6;j++)for(int k=j+1;k<6;k++){
                double[] a=inks[i],b=inks[j],c=inks[k];double ux=b[0]-a[0],uy=b[1]-a[1],uz=b[2]-a[2],vx=c[0]-a[0],vy=c[1]-a[1],vz=c[2]-a[2];
                double x=uy*vz-uz*vy,y=uz*vx-ux*vz,z=ux*vy-uy*vx,len=Math.sqrt(x*x+y*y+z*z);
                if(len<1e-12)continue;x/=len;y/=len;z/=len;
                double d=-(x*a[0]+y*a[1]+z*a[2]),lo=0,hi=0;
                for(double[] p:inks){double side=x*p[0]+y*p[1]+z*p[2]+d;lo=Math.min(lo,side);hi=Math.max(hi,side);}
                if(lo<-1e-8&&hi>1e-8)continue;
                if(hi>1e-8){x=-x;y=-y;z=-z;d=-d;}
                planes.add(new Plane(x,y,z,d));
            }
            // Prefer the same tessellation as the calibrated Skipper lab.
            // Other valid camera palettes can use the remaining tetrahedra.
            int[][] preferred={{4,3,2,1},{5,4,2,1},{5,3,2,0},{5,4,3,0},{5,4,3,2}};
            for(int[] ids:preferred){Tet t=new Tet(ids,inks);if(t.inv!=null)tets.add(t);}
            for(int i=0;i<6;i++)for(int j=i+1;j<6;j++)for(int k=j+1;k<6;k++)for(int n=k+1;n<6;n++){
                Tet t=new Tet(new int[]{i,j,k,n},inks);if(t.inv!=null)tets.add(t);
            }
            usable=!tets.isEmpty()&&planes.size()>=4;
        }
        private float[] column(int h){
            float[] column=cusp.get(h);if(column!=null)return column;
            column=new float[161];double cos=Math.cos(h*Math.PI/180),sin=Math.sin(h*Math.PI/180);
            double[] out=new double[3];
            for(int l=0;l<=160;l++){
                FrameTools.checkpoint(l);
                column[l]=(float)maxChroma(level(l),cos,sin,.45,15,out);
            }
            if(cusp.compareAndSet(h,null,column))return column;
            return cusp.get(h);
        }
        private synchronized Sample[] grid(){
            if(grid!=null)return grid;
            ArrayList<Sample> list=new ArrayList<>();
            for(int a=0;a<=60;a++){
                FrameTools.checkpoint(a);
                for(int b=0;b<=60-a;b++)for(int c=0;c<=60-a-b;c++){
                    int d=60-a-b-c;float[] f={a/60f,b/60f,0,c/60f,d/60f,0};double[] v=new double[3];
                    lab((a*inks[0][0]+b*inks[1][0]+c*inks[3][0]+d*inks[4][0])/60,
                        (a*inks[0][1]+b*inks[1][1]+c*inks[3][1]+d*inks[4][1])/60,
                        (a*inks[0][2]+b*inks[1][2]+c*inks[3][2]+d*inks[4][2])/60,v);
                    list.add(new Sample(v,f,list.size()));
                }
            }
            Sample[] built=list.toArray(new Sample[0]);partition(built,0,built.length-1,0);grid=built;return built;
        }
        private static double level(int index){return .00001+.99998*index/160.;}
        private boolean inside(double[] v){for(Plane p:planes)if(p.at(v)>1e-9)return false;return true;}
        private double maxChroma(double L,double cos,double sin,double C,int steps,double[] out){
            double low=0,high=C;
            for(int i=0;i<steps;i++){double mid=(low+high)*.5;rgb(L,mid*cos,mid*sin,out);if(inside(out))low=mid;else high=mid;}
            return low;
        }
        /** Project source OKLab into the same calibrated hull as Neon. */
        float[] project(double[] q,boolean preserveLightness){
            double L=q[0],C=Math.hypot(q[1],q[2]),angle=Math.atan2(q[2],q[1]),cos=Math.cos(angle),sin=Math.sin(angle);
            double degrees=(angle*180/Math.PI+360)%360;int h=(int)degrees;double f=degrees-h;
            double[] v=new double[3];rgb(L,q[1],q[2],v);double dstL=L;
            if(!preserveLightness&&!inside(v)){
                double best=Double.POSITIVE_INFINITY;
                float[] lower=column(h),upper=column((h+1)%360);
                for(int i=0;i<=160;i++){
                    double l=level(i),cap=lower[i]*(1-f)+upper[i]*f;
                    double dl=L-l,dc=Math.max(C-cap,0),limit=Math.max(Math.abs(dl)-.16,0);
                    double loss=dl*dl+1.65*dc*dc+80*limit*limit;
                    if(loss<best){best=loss;dstL=l;}
                }
            }
            double chroma=maxChroma(dstL,cos,sin,C,16,v)*.998;
            rgb(dstL,chroma*cos,chroma*sin,v);
            for(int i=0;i<3;i++)v[i]=v[i]*(1-1e-7)+centre[i]*1e-7;
            float[] hue=new float[6];
            for(Tet t:tets)if(t.weights(v,hue))return hue;
            Sample[] samples=grid();Best closest=new Best();nearest(samples,0,samples.length-1,0,q,closest);
            return closest.sample.f.clone();
        }
        Recipe recipe(int key,boolean needNear){
            for(;;){
                Recipe prev=recipes.get(key);
                if(prev!=null&&(!needNear||prev.near!=null))return prev;
                double[] q=new double[3];
                lab(linear(((key>>12)*4+1.5)/255),linear(((key>>6&63)*4+1.5)/255),linear(((key&63)*4+1.5)/255),q);
                float[] hue=prev==null?project(q,false):prev.hue,near=null;
                if(needNear){Sample[] samples=grid();Best closest=new Best();nearest(samples,0,samples.length-1,0,q,closest);near=closest.sample.f;}
                Recipe next=new Recipe(hue,near);
                if(recipes.compareAndSet(key,prev,next))return next;
            }
        }
    }
    // Reuse just one palette model; a changed imported LUT with identical ink
    // coordinates shares the model, but never shares the original raster.
    private static volatile Model cached;
    static synchronized Model model(Panel p){
        int[] palette=new int[18];
        for(int i=0;i<6;i++)for(int c=0;c<3;c++)palette[3*i+c]=p.component(i,c);
        if(cached==null||!Arrays.equals(cached.palette,palette))cached=new Model(palette);
        return cached;
    }
    private static int noise(int x,int y,int k){
        int z=x*374761393+y*668265263+k*(int)2246822519L;z=(z^(z>>>13))*1274126177;return z^(z>>>16);
    }
    static void apply(int[] source,int[] pixels,byte[] raw,int w,Panel panel,int mode,int strength){
        apply(source,pixels,raw,w,panel,mode,strength,confidence(source,w),false);
    }
    static void mixedViolet(int[] source,int[] pixels,byte[] raw,int w,Panel panel,int strength){
        apply(source,pixels,raw,w,panel,FIDELITY,strength,0.4,true);
    }
    private static void apply(int[] source,int[] pixels,byte[] raw,int w,Panel panel,int mode,int strength,double scene,boolean violetOnly){
        if(scene==0||strength<=0)return;
        Model m=model(panel);if(!m.usable)return;
        int h=source.length/w;
        float[] row=new float[(w+2)*6],next=new float[row.length],p=new float[6];double[] scratch=new double[3];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,c=source[i],at=(x+1)*6,original=Vision.ink(raw,i);
                float fade=(float)(mask(c,scratch)*scene*clamp(strength/100.));
                if(violetOnly){
                    int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                    fade*=ramp((b-r-4)/25.)*ramp((r-g-2)/15.)*ramp((b-g-9)/20.)*ramp((l-65)/25.)*ramp((237-l)/25.);
                }
                Arrays.fill(p,0);
                if(fade>1e-6){
                    // Honor the independent table-brightness adjustment, while the
                    // activation mask still describes the original edited source.
                    int adjusted=panel.compensate(c);
                    int key=((adjusted>>18&63)<<12)|((adjusted>>10&63)<<6)|(adjusted>>2&63);
                    int r=c>>16&255,g=c>>8&255,b=c&255;
                    double spread=(Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b)))/255.;
                    double chromaMix=mode==FIDELITY?0:mode==POP?.8:.12+.28*(1-ramp((spread-.3)/.5));
                    Recipe mix=m.recipe(key,chromaMix!=0);
                    for(int j=0;j<6;j++)p[j]=fade*(float)(mix.hue[j]*(1-chromaMix)+(mix.near==null?0:mix.near[j])*chromaMix);
                }
                p[original]+=1-fade;
                int win=original;float best=-100;
                for(int j=0;j<6;j++){
                    if(p[j]<1e-6f)continue;
                    float score=p[j]+row[at+j]+.07f*((noise(x,y,j)&65535)/65536f-.5f);
                    if(mode==POP&&p[j]<.90f){
                        if(x-dir>=0&&x-dir<w&&Vision.ink(raw,i-dir)==j)score-=.15f;
                        if(y>0&&Vision.ink(raw,i-w)==j)score-=.15f;
                    }
                    if(score>best){best=score;win=j;}
                }
                for(int j=0;j<6;j++){
                    float e=Math.max(-1,Math.min(1,p[j]+row[at+j]-(j==win?1:0)));
                    if(x+dir>=0&&x+dir<w)row[at+dir*6+j]+=e*7f/16;
                    if(y+1<h){
                        if(x-dir>=0&&x-dir<w)next[at-dir*6+j]+=e*3f/16;
                        next[at+j]+=e*5f/16;
                        if(x+dir>=0&&x+dir<w)next[at+dir*6+j]+=e/16;
                    }
                }
                int shift=(1-i%2)*4;raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[win]<<shift));
                pixels[i]=Photo.palette[win];
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
    }
    private NeonGamut(){}
}
