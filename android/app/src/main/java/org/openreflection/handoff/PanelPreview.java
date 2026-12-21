// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Viewing-distance approximation of physical ink dots and measured interactions.
 *  Local coverage estimates are shared with Auto; no change to transmitted bytes. */
final class PanelPreview {
    private static final int Q=1023;
    private static final int[] LINEAR=new int[256],ENCODED=new int[Q+1];
    static {
        for(int i=0;i<256;i++)LINEAR[i]=(int)Math.round(CalibrationSheet.LINEAR[i]*Q);
        for(int i=0;i<=Q;i++)ENCODED[i]=CalibrationSheet.encoded(i/(double)Q);
    }
    static int radius(int width,int distance,boolean ringlet){
        return Math.round((distance==1?1:distance==2?2:distance==3?4:0)*width/1200f*(ringlet?1.33f:1));
    }
    // The renderer owns immutable rasters. A new raster, ink set or geometry
    // invalidates the base; distance changes reuse the decoded linear pixels.
    static final class Memo {
        private byte[] raw;
        private int[] inks,base;
        private int width;
        private Prepared prepared;
        boolean baseHit,proofHit;
        void clear(){raw=null;inks=null;base=null;prepared=null;baseHit=proofHit=false;}
        int[] base(byte[] bytes,int[] colours,int w){
            baseHit=raw==bytes&&width==w&&Arrays.equals(inks,colours)&&base!=null;
            if(!baseHit){
                clear();
                int[] linear=decode(bytes,colours);
                raw=bytes;inks=colours.clone();width=w;base=linear;
            }
            return base;
        }
    }
    private static final class Prepared {
        final int radius,width,height,step,cols,rows;
        final int[] linear;
        final float[] correction,fx,fy;
        final int[] x0,x1,y0,y1;
        Prepared(int radius,int width,int[] linear,float[] correction){
            this.radius=radius;this.width=width;this.linear=linear;this.correction=correction;
            height=linear.length/width;step=Math.max(4,radius*2);
            cols=(width+step-1)/step;rows=(height+step-1)/step;
            x0=new int[width];x1=new int[width];fx=new float[width];
            y0=new int[height];y1=new int[height];fy=new float[height];
            axis(width,cols,step,x0,x1,fx);axis(height,rows,step,y0,y1,fy);
        }
        private static void axis(int size,int cells,int step,int[] lo,int[] hi,float[] frac){
            for(int i=0;i<size;i++){
                double v=Math.max(0,Math.min(cells-1,(i+.5)/step-.5));
                lo[i]=(int)v;hi[i]=Math.min(cells-1,lo[i]+1);frac[i]=(float)(v-lo[i]);
            }
        }
    }
    static int[] render(byte[] raw,int[] inks,int width,int lamp,int distance,boolean ringlet){
        return render(raw,inks,width,lamp,distance,ringlet,null);
    }
    static int[] render(byte[] raw,int[] inks,int width,int lamp,int distance,boolean ringlet,Memo memo){
        if(memo!=null)memo.baseHit=memo.proofHit=false;
        if(inks.length<=6){int[] display=Studio.unpack(raw,inks);LocalEdits.simulate(display,width,lamp,distance,ringlet);return display;}
        PigmentModel model=PigmentModel.of(inks);
        if(model==null){int[] display=Studio.unpack(raw,inks);LocalEdits.simulate(display,width,lamp,distance,ringlet);return display;}
        int radius=radius(width,distance,ringlet);
        if(radius==0&&lamp==0)return Studio.unpack(raw,inks);
        int[] base=memo==null?decode(raw,inks):memo.base(raw,inks,width);
        Prepared proof=memo==null?null:memo.prepared;
        if(proof==null||proof.radius!=radius){
            int[] linear=base;
            if(radius>0){
                int[] temp=new int[base.length];linear=new int[base.length];
                TriangleBlur.apply(base,temp,width,radius,1,10,true);
                TriangleBlur.apply(temp,linear,width,radius,width,10,true);
            }
            float[] correction=radius==0?null:corrections(raw,width,base.length/width,radius,model);
            proof=new Prepared(radius,width,linear,correction);
            if(memo!=null)memo.prepared=proof;
        }else memo.proofHit=true;
        // Lighting is applied last; changing the lamp needs no re-mixing.
        return illuminate(proof,lamp);
    }
    private static int[] decode(byte[] raw,int[] inks){
        int[] linear=Studio.unpack(raw,inks);
        RenderWorkers.ranges(linear.length,linear.length,(start,end)->{
            for(int i=start;i<end;i++){
                if((i&4095)==0)FrameTools.checkpoint(0);
                int c=linear[i];linear[i]=LINEAR[Ultra.ch(c,16)]<<20|LINEAR[Ultra.ch(c,8)]<<10|LINEAR[Ultra.ch(c,0)];
            }
        });
        return linear;
    }
    // Small direct-mapped exact recipe memo (9 bits/count; max neighbourhood 400).
    // Collisions evict rather than approximating a different mixture.
    private static final class MixMemo {
        final long[] keys=new long[4096];
        final float[] values=new float[4096*3];
        final PigmentModel.Mixer mixer;
        MixMemo(PigmentModel model){mixer=model.new Mixer();}
        void get(int[] counts,int total,float[] out,int at){
            long key=0;for(int count:counts)key=(key<<9)|count;
            int index=(int)((key*0x9e3779b97f4a7c15L)>>>52);
            int pos=index*3;
            if(keys[index]!=key){
                mixer.correction(counts,total,Q,values,pos);keys[index]=key;
            }
            System.arraycopy(values,pos,out,at,3);
        }
    }
    private static float[] corrections(byte[] raw,int width,int height,int radius,PigmentModel model){
        int step=Math.max(4,radius*2),cols=(width+step-1)/step,rows=(height+step-1)/step;
        float[] out=new float[cols*rows*3];
        int[] columns=new int[width*6],counts=new int[6];
        MixMemo memo=new MixMemo(model);
        int oldTop=0,oldBottom=0;
        for(int y=0;y<rows;y++){
            FrameTools.checkpoint(y);
            int top=Math.max(0,y*step-radius),bottom=Math.min(height,(y+1)*step+radius);
            for(int v=oldTop;v<top;v++)for(int x=0;x<width;x++)columns[x*6+Vision.ink(raw,v*width+x)]--;
            for(int v=oldBottom;v<bottom;v++)for(int x=0;x<width;x++)columns[x*6+Vision.ink(raw,v*width+x)]++;
            oldTop=top;oldBottom=bottom;
            Arrays.fill(counts,0);
            int oldLeft=0,oldRight=0;
            for(int x=0;x<cols;x++){
                int left=Math.max(0,x*step-radius),right=Math.min(width,(x+1)*step+radius);
                for(int u=oldLeft;u<left;u++)for(int k=0;k<6;k++)counts[k]-=columns[u*6+k];
                for(int u=oldRight;u<right;u++)for(int k=0;k<6;k++)counts[k]+=columns[u*6+k];
                oldLeft=left;oldRight=right;
                memo.get(counts,(right-left)*(bottom-top),out,(y*cols+x)*3);
            }
        }
        return out;
    }
    private static int[] illuminate(Prepared p,int lamp){
        double rr=lamp==2?.73:lamp==3?.34:1,gg=lamp==1?.81:lamp==2?.90:lamp==3?.31:1,bb=lamp==1?.54:lamp==3?.27:1;
        int[] display=new int[p.linear.length];
        RenderWorkers.rows(p.width,p.height,y->{
            float v=p.fy[y];
            int top=p.y0[y]*p.cols*3,bottom=p.y1[y]*p.cols*3;
            for(int x=0;x<p.width;x++){
                int i=y*p.width+x,c=p.linear[i];
                int left=p.x0[x]*3,right=p.x1[x]*3;float u=p.fx[x];
                int rgb=0xff000000;
                for(int k=0;k<3;k++){
                    float d=0;
                    if(p.correction!=null){
                        float a=p.correction[top+left+k]*(1-u)+p.correction[top+right+k]*u;
                        float b=p.correction[bottom+left+k]*(1-u)+p.correction[bottom+right+k]*u;
                        d=a*(1-v)+b*v;
                    }
                    double gain=k==0?rr:k==1?gg:bb;
                    int value=(int)Math.round(((c>>(20-10*k)&Q)+d)*gain);
                    rgb|=ENCODED[Math.max(0,Math.min(Q,value))]<<(16-8*k);
                }
                display[i]=rgb;
            }
        });
        return display;
    }
}
