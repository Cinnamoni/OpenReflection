// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Local source-referred charcoal fractions with no paper in dark interiors. */
final class CharcoalCoat {
    static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static void apply(int[] source,int[] pixels,byte[] raw,int w,int strength){
        int h=source.length/w,reach=Math.max(1,Math.round(w*4/1200f));
        float[] row=new float[6*(w+2)],next=new float[row.length],p=new float[6];
        // Response of R/G/B relative to black in Studio.PAPER.
        // Solve the 3x3 affine mixture for the desired source-referred RGB.
        final double det=128*(64*80-40*24)-16*(16*80-40*16)+16*(16*24-64*16);
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),base=Vision.ink(raw,i),q=6*(x+1);
                int span=Cartoon.spread(r,g,b);
                float fade=ramp((l-4)/9f)*ramp((125-l)/30f)*ramp((42-span)/18f)*strength/100f;
                // Deep source shadows use no paper. Preserve a real glint
                // at the edge of a bright highlight, and do not tint gray ramps
                // outside this narrowly selected Balanced scene.
                boolean deep=l<64;
                if(deep&&base==1&&x>0&&x<w-1&&y>0&&y<h-1){
                    int hi=0;for(int oy=-1;oy<=1;oy++)for(int ox=-1;ox<=1;ox++)hi=Math.max(hi,Quality.luma(source[i+oy*w+ox]));
                    deep=hi<100;
                }
                if(fade<=.00001f&&!deep)continue;
                // Restore a gentle dark-to-light response, with bounded
                // source-neighbour detail relief (never an unsharp halo).
                float Y=.48f*Math.max(0,l-5);
                if(x>=reach&&x<w-reach&&y>=reach&&y<h-reach){
                    int a=Quality.luma(source[i-reach]),d=Quality.luma(source[i+reach]),u=Quality.luma(source[i-reach*w]),v=Quality.luma(source[i+reach*w]);
                    float local=(a+d+u+v)*.25f;
                    float gap=Math.max(Math.max(Math.abs(l-a),Math.abs(l-d)),Math.max(Math.abs(l-u),Math.abs(l-v)));
                    Y=Math.max(0,Y+1.2f*Math.max(-10,Math.min(10,l-local))*ramp((40-gap)/20f));
                }
                float U=.46f*(r-g),V=.46f*(b-g);
                float G=Y-.211f*U-.074f*V,R=G+U,B=G+V;
                float red=(float)Math.max(0,(R*(64*80-40*24)-16*(G*80-40*B)+16*(G*24-64*B))/det);
                float green=(float)Math.max(0,(128*(G*80-40*B)-R*(16*80-40*16)+16*(16*B-16*G))/det);
                float blue=(float)Math.max(0,(128*(64*B-24*G)-16*(16*B-16*G)+R*(16*24-64*16))/det);
                float sum=red+green+blue;
                if(sum>1){red/=sum;green/=sum;blue/=sum;sum=1;}
                Arrays.fill(p,0);p[0]=(1-sum)*fade;p[3]=red*fade;p[4]=blue*fade;p[5]=green*fade;
                p[base]+=1-fade;
                if(deep&&p[1]>0){p[0]+=p[1];p[1]=0;}
                int win=base;float best=-100;
                for(int j=0;j<6;j++){
                    float v=p[j]+row[q+j]+.07f*(Regional.GrayNoise.at(x+13*j,y+17*j)-.5f);
                    // Penalize adjacent cool specks, but retain their
                    // accumulated fractional residual to preserve the mean.
                    if((j==4||j==5)&&p[j]<.75f){
                        float penalty=.15f*(j==4?1:.7f);
                        if(x-dir>=0&&x-dir<w&&Vision.ink(raw,i-dir)==j)v-=penalty;
                        if(y>0&&Vision.ink(raw,i-w)==j)v-=penalty;
                    }
                    if(p[j]>.00001f&&v>best){best=v;win=j;}
                }
                for(int j=0;j<6;j++){
                    float e=Math.max(-1,Math.min(1,p[j]+row[q+j]-(j==win?1:0)));
                    row[q+dir*6+j]+=e*7/16;next[q-dir*6+j]+=e*3/16;next[q+j]+=e*5/16;next[q+dir*6+j]+=e/16;
                }
                int shift=(1-i%2)*4;raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[win]<<shift));pixels[i]=Photo.palette[win];
            }
            float[] swap=row;row=next;next=swap;Arrays.fill(next,0);
        }
    }
    private CharcoalCoat(){}
}
