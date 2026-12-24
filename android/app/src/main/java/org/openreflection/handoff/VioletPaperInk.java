// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;
/** Four-pigment source-referred violet projection for built-in Skipper.
 * Fixed estimated paper anchors approximate achievable violet illumination;
 * only local midtone violet receives the feathered fraction diffusion.
 * No additional white is allowed in protected dark interiors. */
final class VioletPaperInk {
    private static final int[] ID={0,1,3,4};
    private static final double[][] PAPER=new double[4][3];
    static {for(int i=0;i<4;i++){int c=Studio.PAPER[ID[i]];PAPER[i][0]=c>>16&255;PAPER[i][1]=c>>8&255;PAPER[i][2]=c&255;}}
    private static final class Face {
        final int[] ids;final double[][] inv;final double[][] d;
        Face(int[] ids){this.ids=ids;int n=ids.length-1;d=new double[n][3];double[] a=transform(PAPER[ids[n]]);
            for(int i=0;i<n;i++){double[] q=transform(PAPER[ids[i]]);for(int j=0;j<3;j++)d[i][j]=q[j]-a[j];}
            double[][] g=new double[n][2*n];for(int i=0;i<n;i++){for(int j=0;j<n;j++)for(int k=0;k<3;k++)g[i][j]+=d[i][k]*d[j][k];g[i][i+n]=1;}
            for(int i=0;i<n;i++){int pivot=i;for(int j=i+1;j<n;j++)if(Math.abs(g[j][i])>Math.abs(g[pivot][i]))pivot=j;double[] tmp=g[i];g[i]=g[pivot];g[pivot]=tmp;double t=g[i][i];for(int j=0;j<2*n;j++)g[i][j]/=t;for(int k=0;k<n;k++)if(k!=i){double f=g[k][i];for(int j=0;j<2*n;j++)g[k][j]-=f*g[i][j];}}
            inv=new double[n][n];for(int i=0;i<n;i++)System.arraycopy(g[i],n,inv[i],0,n);
        }
    }
    // Fixed estimated paper anchors, same as the Spectra 6 simulation; these
    // fractions are an approximation, not physical reflectance calibration.
    private static double[] transform(double[] c){double r=c[0],g=c[1],b=c[2];return new double[]{1.25*(.2126*r+.7152*g+.0722*b),.7*(r-g),.9*(b-(r+g)*.5)};}
    private static final Face[] FACES;
    static {List<Face> fs=new ArrayList<>();for(int m=1;m<16;m++){int[] a=new int[Integer.bitCount(m)];int at=0;for(int i=0;i<4;i++)if((m&(1<<i))!=0)a[at++]=i;fs.add(new Face(a));}FACES=fs.toArray(new Face[0]);}
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static float[] recipe(int key){
        double[] t=transform(new double[]{4*(key>>12&63)+1.5,4*(key>>6&63)+1.5,4*(key&63)+1.5});
        double best=Double.POSITIVE_INFINITY;float[] result=new float[6];
        for(Face f:FACES){int n=f.ids.length-1;double[] a=transform(PAPER[f.ids[n]]),v=new double[3];for(int j=0;j<3;j++)v[j]=t[j]-a[j];
            double[] b=new double[n],w=new double[n+1];for(int i=0;i<n;i++)for(int j=0;j<3;j++)b[i]+=f.d[i][j]*v[j];
            w[n]=1;boolean good=true;for(int i=0;i<n;i++){for(int j=0;j<n;j++)w[i]+=f.inv[i][j]*b[j];w[n]-=w[i];if(w[i]<-1e-6)good=false;}
            if(w[n]<-1e-6||!good)continue;double loss=0;for(int j=0;j<3;j++){double d=v[j];for(int i=0;i<n;i++)d-=w[i]*f.d[i][j];loss+=d*d;}
            if(loss<best){best=loss;Arrays.fill(result,0);for(int i=0;i<=n;i++)result[ID[f.ids[i]]]=(float)Math.max(0,w[i]);}
        }
        return result;
    }
    static void apply(int[]src,int[] pixels,byte[] raw,int w,int strength,boolean[] protect){
        if(strength<=0)return;int h=src.length/w;float[][] recipes=new float[1<<18][];
        float[] row=new float[(w+2)*6],next=new float[row.length],p=new float[6];
        for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
        for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b),q=(x+1)*6,original=Vision.ink(raw,i);
            float m=strength/100f*ramp((r-g-1)/12f)*ramp((b-g-5)/18f)*ramp((b-r+5)/12f)*ramp((l-65)/27f)*ramp((240-l)/30f)*ramp((105-span)/35f);
            if(m<=1e-6f)continue;
            int key=((r>>2)<<12)|((g>>2)<<6)|(b>>2);float[] frac=recipes[key];if(frac==null)recipes[key]=frac=recipe(key);
            for(int j=0;j<6;j++)p[j]=m*frac[j];p[original]+=1-m;
            if(protect[i]&&p[1]>0){p[0]+=p[1];p[1]=0;}
            int win=original;float best=-100;for(int j=0;j<6;j++)if(p[j]>1e-6f){float score=p[j]+row[q+j]+.025f*(Regional.GrayNoise.at(x+13*j,y+17*j)-.5f);if(score>best){best=score;win=j;}}
            for(int j=0;j<6;j++){float e=Math.max(-1,Math.min(1,p[j]+row[q+j]-(j==win?1:0)));row[q+dir*6+j]+=e*7/16;next[q-dir*6+j]+=e*3/16;next[q+j]+=e*5/16;next[q+dir*6+j]+=e/16;}
            int shift=(1-i%2)*4;raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[win]<<shift));pixels[i]=Photo.palette[win];
        }float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
    }
    private VioletPaperInk(){}
}
