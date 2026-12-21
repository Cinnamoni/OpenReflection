// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Projective sampling, spatial neutral-reference normalization and quality checks. */
final class CalibrationScan {
    private static final int[] B=CalibrationSheet.BLACK,W=CalibrationSheet.WHITE;
    private static double clamp(double n,double lo,double hi){return Math.max(lo,Math.min(hi,n));}
    private static int pixel(Finder.Map map,int[] p,int w,int h,double x,double y,float[] pt){
        map.project((x-42)/1116.,(y-46)/1508.,pt,0);
        int u=Math.round(pt[0]),v=Math.round(pt[1]);
        if(u<0||u>=w||v<0||v>=h)throw new IllegalArgumentException("Chart outside photo");
        return p[v*w+u];
    }
    // Decode all 16 bits relative to each ring's dark centre and nearby white field.
    static int page(Finder.Map map,int[] p,int w,int h){
        float[] pt=new float[2];int[] codes=new int[4];
        for(int k=0;k<4;k++){
            int x=k==0||k==3?42:1158,y=k<2?46:1554;
            int dark=Quality.luma(pixel(map,p,w,h,x,y,pt));
            int light=Quality.luma(pixel(map,p,w,h,x+(x<600?78:-78),y+(y<800?35:-35),pt));
            if(light-dark<30)return -1;
            for(int bit=0;bit<4;bit++){
                int sum=0;
                for(int dy=-4;dy<=4;dy+=4)for(int dx=-4;dx<=4;dx+=4)
                    sum+=Quality.luma(pixel(map,p,w,h,CalibrationSheet.tagX(k,bit)+dx,CalibrationSheet.tagY(k)+dy,pt));
                if(sum/9<(light+dark)/2)codes[k]|=1<<bit;
            }
        }
        for(int page=0;page<CalibrationSheet.PAGES;page++){
            boolean yes=true;
            for(int k=0;k<4;k++)yes&=codes[k]==CalibrationSheet.tag(page,k);
            if(yes)return page;
        }
        return -1;
    }
    private static double local(double[][] data,int[] refs,int cell,int ch){
        double u=clamp((CalibrationSheet.cx(cell)-CalibrationSheet.cx(refs[0]))/
            (double)(CalibrationSheet.cx(refs[1])-CalibrationSheet.cx(refs[0])),0,1);
        double v=clamp((CalibrationSheet.cy(cell)-CalibrationSheet.cy(refs[0]))/
            (double)(CalibrationSheet.cy(refs[3])-CalibrationSheet.cy(refs[0])),0,1);
        return (1-v)*((1-u)*data[refs[0]][ch]+u*data[refs[1]][ch])+
            v*((1-u)*data[refs[3]][ch]+u*data[refs[2]][ch]);
    }
    private static double average(double[][] data,int[] refs,int ch){
        double n=0;for(int i:refs)n+=data[i][ch];return n/refs.length;
    }
    private static int score(double error,double limit){return (int)Math.round(clamp(100*(1-error/limit),0,100));}
    static Finder.Result sample(int page,Finder.Map map,int[] p,int w,int h,float[] corners){
        double[][] raw=new double[60][3];
        double[][][] zones=new double[60][9][3];
        float[] pts=new float[120],pt=new float[2];
        for(int i=0;i<60;i++){
            int x=CalibrationSheet.cx(i),y=CalibrationSheet.cy(i);
            map.project((x-42)/1116.,(y-46)/1508.,pts,2*i);
            // 9 independently measured regions. Jittered stratified positions avoid
            // aliasing against the blue-noise tile; each region contributes equally.
            for(int z=0;z<9;z++)for(int row=0;row<12;row++)for(int col=0;col<12;col++){
                double dx=(col+.5+((row*7+col*3+i)%11-5)*.07)*4-24+(z%3-1)*48;
                double dy=(row+.5+((row*3+col*5+i)%11-5)*.07)*2.8-16.8+(z/3-1)*33.6;
                int c=pixel(map,p,w,h,x+dx,y+dy,pt);
                for(int k=0;k<3;k++)zones[i][z][k]+=CalibrationSheet.LINEAR[Ultra.ch(c,k*8)]/144;
            }
            for(int z=0;z<9;z++)for(int k=0;k<3;k++)raw[i][k]+=zones[i][z][k]/9;
        }
        int[] patches=new int[60],colors=new int[51],confidence=new int[60];
        double drift=0,zoneError=0,meanError=0;
        boolean severe=false;int worst=-1;double worstError=0;
        for(int k=0;k<3;k++){
            double lo=average(raw,B,k),hi=average(raw,W,k);
            for(int j=0;j<4;j++){
                double span=raw[W[j]][k]-raw[B[j]][k];
                if(span<.07||CalibrationSheet.encoded(raw[W[j]][k])-CalibrationSheet.encoded(raw[B[j]][k])<40)severe=true;
                if(hi>lo)drift=Math.max(drift,Math.abs(span/(hi-lo)-1));
                if(raw[W[j]][k]>.985)severe=true; // clipped reference, not correctable
            }
        }
        if(drift>.6)severe=true;
        for(int i=0;i<60;i++){
            int c=0xff000000;double spread=0;
            for(int k=0;k<3;k++){
                double lo=average(raw,B,k),hi=average(raw,W,k);
                double localLo=local(raw,B,i,k),localHi=local(raw,W,i,k);
                double gain=clamp((hi-lo)/Math.max(.03,localHi-localLo),.6,1.7);
                int v=CalibrationSheet.encoded(lo+(raw[i][k]-localLo)*gain);
                c|=v<<(8*k);
                for(int z=0;z<9;z++){
                    int sample=CalibrationSheet.encoded(lo+(zones[i][z][k]-localLo)*gain);
                    spread=Math.max(spread,Math.abs(sample-v));
                }
            }
            patches[i]=c;zoneError=Math.max(zoneError,spread);
            confidence[i]=score(spread,60);
            if(spread>42){severe=true;if(worst<0)worst=i;}
        }
        boolean range=true;
        for(int k=0;k<3;k++)if(Ultra.ch(patches[1],k*8)-Ultra.ch(patches[0],k*8)<40)range=false;
        String issue=Recovery.solids(patches);
        if(issue!=null||!range)severe=true;
        System.arraycopy(patches,0,colors,0,6);
        int count=0;
        for(int i=6;i<60;i++){
            int recipe=CalibrationSheet.CELLS[page][i],c=patches[i];
            double error=0;
            for(int s=0;s<=16;s+=8){
                // Mixtures may deviate from linear light; allow real panel nonlinearity
                // rather than fitting the measurements to a predicted average.
                int linear=CalibrationSheet.encoded((page==2?ValidationChart.reference(i,patches,s,true):CalibrationSheet.reference(recipe,patches,s,true)));
                double encoded=page==2?ValidationChart.reference(i,patches,s,false):CalibrationSheet.reference(recipe,patches,s,false);
                int value=Ultra.ch(c,s);
                double distance=value<Math.min(linear,encoded)?Math.min(linear,encoded)-value:
                    Math.max(0,value-Math.max(linear,encoded));
                error=Math.max(error,distance);
            }
            meanError+=error;count++;
            confidence[i]=Math.min(confidence[i],score(error,80));
            if(error>worstError){worstError=error;if(!severe)worst=i;}
            if(i==CalibrationSheet.NEUTRAL&&error>30)severe=true;
            if(recipe>=6&&i!=CalibrationSheet.NEUTRAL)colors[page==1?recipe-CalibrationSheet.STANDARD+6:recipe]=c;
        }
        int[] quality={100,score(drift,.65),score(zoneError,65),score(meanError/count,65)};
        boolean full=!severe&&(page==2||worstError<=48);
        String message=full?"All 60 patches measured. Check the sampling dots and quality report.":
            severe?(issue!=null?issue:"Uneven light, clipping or glare detected. Retake in diffuse light."):
            "Unreliable mixture"+(worst>=0?" in row "+(1+worst/6)+", column "+(1+worst%6):"")+". Retake for full calibration.";
        int[] result=full?colors:severe||page!=0?new int[0]:Arrays.copyOf(colors,6);
        return new Finder.Result(corners,pts,result,page,quality,confidence,message);
    }
}
