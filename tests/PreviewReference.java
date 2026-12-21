// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Viewing-distance approximation of physical ink dots and measured interactions.
 *  Local coverage estimates are shared with Auto; no change to transmitted bytes. */
final class PreviewReference {
    private static final int Q=1023;
    private static final int[] LINEAR=new int[256],ENCODED=new int[Q+1];
    static {
        for(int i=0;i<256;i++)LINEAR[i]=(int)Math.round(CalibrationSheet.LINEAR[i]*Q);
        for(int i=0;i<=Q;i++)ENCODED[i]=CalibrationSheet.encoded(i/(double)Q);
    }
    static int radius(int width,int distance,boolean ringlet){
        return Math.round((distance==1?1:distance==2?2:distance==3?4:0)*width/1200f*(ringlet?1.33f:1));
    }
    static int[] render(byte[] raw,int[] inks,int width,int lamp,int distance,boolean ringlet){
        int[] display=Studio.unpack(raw,inks);
        if(inks.length<=6){LocalEditsReference.simulate(display,width,lamp,distance,ringlet);return display;}
        PigmentModel model=PigmentModel.of(inks);
        if(model==null){LocalEditsReference.simulate(display,width,lamp,distance,ringlet);return display;}
        int radius=radius(width,distance,ringlet),height=display.length/width;
        if(radius==0&&lamp==0)return display;
        int[] linear=new int[display.length];
        for(int i=0;i<display.length;i++){
            int c=display[i];linear[i]=LINEAR[Ultra.ch(c,16)]<<20|LINEAR[Ultra.ch(c,8)]<<10|LINEAR[Ultra.ch(c,0)];
        }
        if(radius>0){
            // Triangular blur in linear light, with exact edge normalization.
            int[] temp=new int[linear.length];
            blur(linear,temp,width,radius,1);
            blur(temp,linear,width,radius,width);
        }
        int step=Math.max(4,radius*2),cols=(width+step-1)/step,rows=(height+step-1)/step;
        float[] correction=radius==0?null:new float[cols*rows*3];
        if(correction!=null){
            int[] counts=new int[6];double[] base=new double[3];
            for(int y=0;y<rows;y++){
                FrameTools.checkpoint(y);
                for(int x=0;x<cols;x++){
                    java.util.Arrays.fill(counts,0);
                    java.util.Arrays.fill(base,0);
                    int sx=x*step,sy=y*step,n=0;
                    for(int v=Math.max(0,sy-radius);v<Math.min(height,sy+step+radius);v++)
                        for(int u=Math.max(0,sx-radius);u<Math.min(width,sx+step+radius);u++){
                            int ink=Vision.ink(raw,v*width+u);counts[ink]++;n++;
                        }
                    double[] mixed=model.predict(model.weights(counts));
                    for(int k=0;k<3;k++){
                        for(int j=0;j<6;j++)base[k]+=counts[j]*CalibrationSheet.LINEAR[Ultra.ch(inks[j],16-8*k)]/n;
                        correction[(y*cols+x)*3+k]=(float)((mixed[k]-base[k])*Q);
                    }
                }
            }
        }
        // Approximate illumination multipliers in linear light (not a spectral model).
        double rr=lamp==2?.73:lamp==3?.34:1,gg=lamp==1?.81:lamp==2?.90:lamp==3?.31:1,bb=lamp==1?.54:lamp==3?.27:1;
        for(int y=0;y<height;y++){
            FrameTools.checkpoint(y);
            double gy=Math.max(0,Math.min(rows-1,(y+.5)/step-.5));
            int y0=(int)gy,y1=Math.min(rows-1,y0+1);float v=(float)(gy-y0);
            for(int x=0;x<width;x++){
                int i=y*width+x,c=linear[i];
                double gx=Math.max(0,Math.min(cols-1,(x+.5)/step-.5));
                int x0=(int)gx,x1=Math.min(cols-1,x0+1);float u=(float)(gx-x0);
                int out=0xff000000;
                for(int k=0;k<3;k++){
                    float d=0;
                    if(correction!=null){
                        float a=correction[(y0*cols+x0)*3+k]*(1-u)+correction[(y0*cols+x1)*3+k]*u;
                        float b=correction[(y1*cols+x0)*3+k]*(1-u)+correction[(y1*cols+x1)*3+k]*u;
                        d=a*(1-v)+b*v;
                    }
                    double gain=k==0?rr:k==1?gg:bb;
                    int value=(int)Math.round(((c>>(20-10*k)&Q)+d)*gain);
                    out|=ENCODED[Math.max(0,Math.min(Q,value))]<<(16-8*k);
                }
                display[i]=out;
            }
        }
        return display;
    }
    private static void blur(int[] from,int[] to,int width,int rad,int step){
        int limit=step==1?width:from.length/width;
        for(int i=0;i<from.length;i++){
            if(i%width==0)FrameTools.checkpoint(i/width);
            int pos=i/step%limit,sum=0,r=0,g=0,b=0;
            for(int k=Math.max(-rad,-pos);k<=Math.min(rad,limit-pos-1);k++){
                int w=rad+1-Math.abs(k),c=from[i+k*step];sum+=w;
                r+=w*(c>>20&Q);g+=w*(c>>10&Q);b+=w*(c&Q);
            }
            to[i]=((r+sum/2)/sum)<<20|((g+sum/2)/sum)<<10|((b+sum/2)/sum);
        }
    }
}
