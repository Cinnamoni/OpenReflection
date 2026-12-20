// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

// https://docs.paperlesspaper.de/panels/dke-13-3-inch
// DEPG1330RTE133F5HP, camera estimates. First six: W K R Y B G.
// Then each unordered pair in that order, 25/50/75% of the first ink.
final class Dke133 {
    static final String NAME="Paperlesspaper DKE 13.3";
    private static final int[] RGB={

        0xC0C0C5,0x212A39,0xA3212C,0xCFBF21,0x0757AD,0x4E6B58,
        0x4E505D,0x6D6F80,0x969BA9,
        0xA75D5F,0xAC8386,0xB4A3AB,
        0xCCC02C,0xCBBD6C,0xC5BEA7,
        0x416FAD,0x718BB9,0x9EA9BC,
        0x738061,0x979972,0xADADA3,
        0x911F33,0x732635,0x562538,
        0xA89930,0x857231,0x5A4F3E,
        0x154B94,0x253F78,0x1D3152,
        0x4F5C48,0x564C3F,0x3D343D,
        0xC7A926,0xBF8E25,0xB4632D,
        0x3D5196,0x674F79,0x8F4163,
        0x766347,0x905C36,0x9B4331,
        0x687B99,0x9C9F80,0xB8B03A,
        0x7E893F,0xA3A42F,0xBBB22A,
        0x416469,0x306170,0x195D8F
    };
    static final Panel TABLE=Panel.measuredGrid(build());

    static int sample(int i,int k){return clip(255.0*(channel(RGB[i],k)-channel(RGB[1],k))/(channel(RGB[0],k)-channel(RGB[1],k)));}
    private static int channel(int c,int k){return (c>>(16-8*k))&255;}
    private static int clip(double x){return (int)Math.round(Math.max(0,Math.min(255,x)));}
    private static byte[] build(){
        int[] order={1,0,3,2,4,5}; // Photo order
        int[][] sw=new int[51][3];
        double[][] delta=new double[51][3];
        for(int i=0;i<51;i++)for(int k=0;k<3;k++){
            int black=channel(RGB[1],k),white=channel(RGB[0],k);
            sw[i][k]=clip(255.0*(channel(RGB[i],k)-black)/(white-black));
        }
        // Inverse correction: measured appearance -> nominal diffusion mean.
        int n=6;
        for(int a=0;a<6;a++)for(int b=a+1;b<6;b++)for(int q=1;q<=3;q++,n++)
            for(int k=0;k<3;k++)
                delta[n][k]=(q*sw[a][k]+(4-q)*sw[b][k])*.25-sw[n][k];

        // Monotone neutral curve from the three measured white/black patches.
        double[] gray={0,0,0,0,255};
        for(int q=1;q<=3;q++){
            int[] c=sw[5+q];
            gray[q]=(54*c[0]+183*c[1]+19*c[2])/256.;
        }
        int size=64*64*64;
        byte[] out=new byte[18+4*size];
        for(int i=0;i<6;i++)for(int k=0;k<3;k++)out[3*i+k]=(byte)sw[order[i]][k];
        for(int i=0;i<size;i++){
            int r=((i>>12)*255)/63,g=((i>>6&63)*255)/63,b=((i&63)*255)/63;
            double sum=0,dr=0,dg=0,db=0;
            int best=Integer.MAX_VALUE,pick=0;
            for(int j=0;j<51;j++){
                int x=r-sw[j][0],y=g-sw[j][1],z=b-sw[j][2];
                int d=3*x*x+5*y*y+2*z*z;
                if(j<6&&d<best){best=d;pick=order[j];}
                // Regularized inverse-distance weighting. Fade outside measured gamut.
                double t=360.0/(360+d);
                double w=t*t;
                sum+=w;
                dr+=w*delta[j][0];dg+=w*delta[j][1];db+=w*delta[j][2];
            }
            // Some pale yellow mixtures nearly coincide with solid yellow.
            double scale=Math.min(1,best/1800.)/(sum+.0004);
            double y=(54*r+183*g+19*b)/256.;
            int q=0;
            while(q<3&&y>gray[q+1])q++;
            double shift=63.75*(q+(y-gray[q])/(gray[q+1]-gray[q]))-y;
            int spread=Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b));
            double color=Math.max(0,Math.min(1,(spread-6)/32.));
            color=color*color*(3-2*color);
            scale*=color;
            shift*=1-color;
            int pos=18+3*i;
            out[pos]=(byte)clip(r+dr*scale+shift);
            out[pos+1]=(byte)clip(g+dg*scale+shift);
            out[pos+2]=(byte)clip(b+db*scale+shift);
            out[18+3*size+i]=(byte)pick;
        }
        return out;
    }
}
