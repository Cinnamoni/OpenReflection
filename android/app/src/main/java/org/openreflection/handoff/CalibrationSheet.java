// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Versioned, directly packed Spectra 6 calibration charts. No rendering LUT is used. */
final class CalibrationSheet {
    static final int PATCHES=60, STANDARD=51, PROFESSIONAL=96;
    static final int X=60,Y=140,CW=180,CH=132;
    static final int[] BLACK={6,11,59,54}, WHITE={7,10,58,55};
    static final int NEUTRAL=29;
    static final int PAGES=3;
    private static final int[][] TAGS={{1,2,4,7},{8,11,13,14},{3,5,6,9}};
    // Each recipe is six pigment coverages, in eighths. Stable order for persisted arrays.
    static final int[][] RECIPES=new int[PROFESSIONAL][6];
    static final int[][] CELLS=new int[PAGES][PATCHES];
    static {
        for(int i=0;i<6;i++)RECIPES[i][i]=8;
        for(int i=6;i<STANDARD;i++){
            RECIPES[i][LabSheet.left[i]]=8-2*LabSheet.amount[i];
            RECIPES[i][LabSheet.right[i]]=2*LabSheet.amount[i];
        }
        int n=STANDARD;
        for(int a=0;a<6;a++)for(int b=a+1;b<6;b++)for(int c=b+1;c<6;c++){
            // Balanced mixture and a dominant-pigment variant for every triple.
            int dominant=(a+b+c)%3, second=(dominant+1)%3;
            int[] ids={a,b,c};
            Arrays.fill(RECIPES[n],0);
            RECIPES[n][ids[dominant]]=2;RECIPES[n][ids[second]]=3;
            RECIPES[n++][ids[(dominant+2)%3]]=3;
            RECIPES[n][a]=RECIPES[n][b]=RECIPES[n][c]=2;
            RECIPES[n++][ids[dominant]]=4;
        }
        // Extra white/red/blue, white/red/yellow, white/blue/green, black/red/blue,
        // black/yellow/green: pastels, warm tones, cyan, purple and shadow greens.
        int[][] extra={{1,3,4},{1,2,3},{1,4,5},{0,3,4},{0,2,5}};
        for(int[] ids:extra){RECIPES[n][ids[0]]=4;RECIPES[n][ids[1]]=3;RECIPES[n++][ids[2]]=1;}
        if(n!=PROFESSIONAL)throw new AssertionError();
        for(int page=0;page<PAGES;page++){
            Arrays.fill(CELLS[page],-1);
            for(int v:BLACK)CELLS[page][v]=0;
            for(int v:WHITE)CELLS[page][v]=1;
            CELLS[page][NEUTRAL]=7; // 50% black/white
            for(int i=0;i<6;i++)CELLS[page][i]=i;
            int index=page==1?STANDARD:6;
            for(int i=6;i<PATCHES;i++)if(CELLS[page][i]<0)CELLS[page][i]=index++;
            if(index!=(page==1?PROFESSIONAL:STANDARD))throw new AssertionError();
        }
    }
    static boolean validLength(int n){return n==6||n==STANDARD||n==PROFESSIONAL;}
    static int cx(int cell){return X+CW*(cell%6)+CW/2;}
    static int cy(int cell){return Y+CH*(cell/6)+CH/2;}
    static int tagX(int corner,int bit){return corner==0||corner==3?120+24*bit:1079-24*bit;}
    static int tagY(int corner){return corner<2?46:1553;}
    static int tag(int page,int corner){return TAGS[page][corner];}
    static int pigment(int recipe,int rank){
        int sum=0;
        for(int i=0;i<6;i++)if(rank<(sum+=RECIPES[recipe][i]*512))return i;
        throw new AssertionError();
    }
    private static final int[][] DIGITS={{4,12,4,4,4,4,14},{14,17,1,2,4,8,31},{30,1,1,14,1,1,30}};
    static byte[] chart(int page){
        if(page<0||page>=PAGES)throw new IllegalArgumentException("Unknown chart page");
        byte[] out=new byte[Studio.SIZE];
        for(int y=0;y<1600;y++)for(int x=0;x<1200;x++){
            int u=x-X,v=y-Y,id=1;
            if(u>=0&&u<6*CW&&v>=0&&v<10*CH){
                int cell=v/CH*6+u/CW;
                int margin=Math.min(Math.min(u%CW,CW-1-u%CW),Math.min(v%CH,CH-1-v%CH));
                if(margin>=9){
                    int rank=Noise.TILE[((y+cell*13)&63)*64+((x+cell*19)&63)];
                    id=page==2?ValidationChart.pigment(cell,rank):pigment(CELLS[page][cell],rank);
                }
            }
            int mx=Math.min(x,1199-x),my=Math.min(y,1599-y);
            if(mx<84&&my<92){
                int dx=2*mx-83,dy=2*my-91,r=dx*dx+dy*dy;
                id=r<=900||r>=2500&&r<=4900?0:1;
            }
            // Distinct four-bit tags identify each corner and page.
            if(y<65||y>1534)for(int k=0;k<4;k++)if(Math.abs(y-tagY(k))<=10)
                for(int b=0;b<4;b++)if(Math.abs(x-tagX(k,b))<=8)
                    id=(tag(page,k)&(1<<b))!=0?0:1;
            // Human-readable page number, away from machine-readable marks.
            if(x>=580&&x<620&&y>=48&&y<104&&
               (DIGITS[page][(y-48)/8]&(1<<(4-(x-580)/8)))!=0)id=0;
            out[y*600+x/2]|=(byte)(Photo.codes[id]<<((x&1)==0?4:0));
        }
        return out;
    }
    static final double[] LINEAR=new double[256];
    static {
        for(int i=0;i<256;i++){double v=i/255.;LINEAR[i]=v<=.04045?v/12.92:Math.pow((v+.055)/1.055,2.4);}
    }
    static int encoded(double v){
        v=Math.max(0,Math.min(1,v));
        return Render.clip((int)Math.round(255*(v<=.0031308?12.92*v:1.055*Math.pow(v,1/2.4)-.055)));
    }
    static double reference(int recipe,int[] paper,int shift,boolean linear){
        double value=0;
        for(int k=0;k<6;k++){
            int c=Ultra.ch(paper[k],shift);
            value+=RECIPES[recipe][k]*(linear?LINEAR[c]:c)/8.;
        }
        return value;
    }
    /** Match the two photos' neutral endpoints, but reject changed illumination/ink hues. */
    static int[] combine(int[] first,int[] second){
        if(first.length!=STANDARD||second.length!=STANDARD||!DerivedTableBank.validSamples(first)
            ||!DerivedTableBank.validSamples(second))throw new IllegalArgumentException("Both full sheets are required");
        int[] result=Arrays.copyOf(first,PROFESSIONAL);
        for(int i=0;i<51;i++){
            int c=0xff000000;
            for(int s=0;s<=16;s+=8){
                double lo=LINEAR[Ultra.ch(second[0],s)],hi=LINEAR[Ultra.ch(second[1],s)];
                double a=LINEAR[Ultra.ch(first[0],s)],b=LINEAR[Ultra.ch(first[1],s)];
                int value=encoded(a+(LINEAR[Ultra.ch(second[i],s)]-lo)*(b-a)/(hi-lo));
                if(i<6&&Math.abs(value-Ultra.ch(first[i],s))>28)
                    throw new IllegalArgumentException("The two sheets have different lighting or ink colours. Retake sheet 2.");
                c|=value<<s;
            }
            if(i>=6)result[STANDARD+i-6]=c;
        }
        return result;
    }
}
