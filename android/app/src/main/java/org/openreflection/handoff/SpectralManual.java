// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.ArrayList;
import java.util.Arrays;

/** Explicit manual finishes for a LUT expressed in affine pigment coordinates. */
final class SpectralManual {
    static byte[] diffuse(int[] pixels,Panel map,int mode,int strength,int edge){
        if(mode==5||strength==0)return map.raster(pixels,0,0);
        if(mode==1)return map.raster(pixels,strength,edge);
        if(map.styles!=null){
            Look.applyTable(pixels,map);
            map=map.forMappedTargets();
        }
        int w=FrameTools.width(pixels),h=pixels.length/w;
        int[] kernel=Render.kernels[mode];
        float scale=strength/(100f*Render.div[mode]);
        float[][] rows=new float[3][(w+4)*3];
        float[] value=new float[3],error=new float[3];
        byte[] raw=new byte[pixels.length/2];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            int dir=mode==0||(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=3*(x+2),source=pixels[i],target=map.mapped(source),key=0;
                for(int k=0;k<3;k++){
                    value[k]=Math.max(0,Math.min(255,(target>>(16-8*k)&255)+rows[0][q+k]));
                    key=(key<<6)|((int)value[k]>>2);
                }
                int ink=map.choose(key);
                pixels[i]=Photo.palette[ink];
                raw[i/2]|=(byte)(Photo.codes[ink]<<((1-i%2)*4));
                for(int k=0;k<3;k++)error[k]=value[k]-map.component(ink,k);
                for(int n=0;n<kernel.length;n+=3){
                    int dx=dir*kernel[n],dy=kernel[n+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float gate=edge==0?1:Quality.gate(source,pixels[i+dy*w+dx],edge)/100f;
                    float weight=kernel[n+2]*scale*gate;
                    for(int k=0;k<3;k++)rows[dy][q+3*dx+k]+=error[k]*weight;
                }
            }
            float[] old=rows[0];rows[0]=rows[1];rows[1]=rows[2];rows[2]=old;Arrays.fill(old,0);
        }
        return raw;
    }

    static void nominal(int[] pixels,Panel panel){
        // Apply the LUT exactly once, including brightness and adaptive
        // style derivatives. Translate each target through its ink mixture.
        Look.applyTable(pixels,panel);
        RenderWorkers.ranges(pixels.length,pixels.length,(start,end)->{
            Bridge bridge=new Bridge(panel);
            for(int i=start;i<end;i++){
                if((i&4095)==0)FrameTools.checkpoint(0);
                pixels[i]=bridge.convert(pixels[i]);
            }
        });
    }

    /** Translate a calibrated target to the legacy RGB ink basis using
     * barycentric weights. All tetrahedra are precomputed; out-of-hull
     * targets use the closest clamped mixture, not arbitrary RGB channels.
     */
    static final class Bridge {
        private final double[][] physical=new double[6][3];
        private final ArrayList<NeonGamut.Tet> tets=new ArrayList<>();
        private final double[] weight=new double[4];
        private final int[] keys=new int[65536],values=new int[65536];
        Bridge(Panel panel){
            for(int ink=0;ink<6;ink++)for(int k=0;k<3;k++)physical[ink][k]=panel.component(ink,k);
            for(int a=0;a<3;a++)for(int b=a+1;b<4;b++)for(int c=b+1;c<5;c++)for(int d=c+1;d<6;d++){
                NeonGamut.Tet tet=new NeonGamut.Tet(new int[]{a,b,c,d},physical);
                if(tet.inv!=null)tets.add(tet);
            }
        }
        int convert(int target){
            int slot=((target^(target>>>12))*0x9e3779b9)>>>16;
            if(keys[slot]==target&&values[slot]!=0)return values[slot];
            double r=target>>16&255,g=target>>8&255,b=target&255;
            int result=InkModel.rgb[0];double bestError=Double.POSITIVE_INFINITY,bestVariance=Double.POSITIVE_INFINITY;
            for(NeonGamut.Tet tet:tets){
                double x=r-tet.origin[0],y=g-tet.origin[1],z=b-tet.origin[2];
                for(int i=0;i<3;i++)weight[i]=tet.inv[i][0]*x+tet.inv[i][1]*y+tet.inv[i][2]*z;
                weight[3]=1-weight[0]-weight[1]-weight[2];
                double sum=0;for(int i=0;i<4;i++){weight[i]=Math.max(0,weight[i]);sum+=weight[i];}
                double rr=0,gg=0,bb=0,nr=0,ng=0,nb=0,variance=0;
                for(int i=0;i<4;i++){
                    int ink=tet.ids[i],rgb=InkModel.rgb[ink];double w=weight[i]/sum;
                    double[] p=physical[ink];
                    rr+=w*p[0];gg+=w*p[1];bb+=w*p[2];
                    nr+=w*(rgb>>16&255);ng+=w*(rgb>>8&255);nb+=w*(rgb&255);
                    variance+=w*((p[0]-r)*(p[0]-r)+(p[1]-g)*(p[1]-g)+(p[2]-b)*(p[2]-b));
                }
                double error=(rr-r)*(rr-r)+(gg-g)*(gg-g)+(bb-b)*(bb-b);
                if(error<bestError-1e-6||Math.abs(error-bestError)<=1e-6&&variance<bestVariance){
                    bestError=error;bestVariance=variance;
                    result=Ultra.rgb(Render.clip((int)Math.round(nr)),Render.clip((int)Math.round(ng)),Render.clip((int)Math.round(nb)));
                }
            }
            keys[slot]=target;values[slot]=result;
            return result;
        }
    }
    private SpectralManual(){}
}
