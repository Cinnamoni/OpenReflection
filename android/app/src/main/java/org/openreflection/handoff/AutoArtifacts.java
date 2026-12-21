// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Native-raster checks on source-selected windows, independent of draft rendering order. */
final class AutoArtifacts {
    private static final int TILE=48, STEP=4, CELLS=TILE/STEP;
    static double[] measure(int[] source,byte[] raster,int[] paper,int w,int left,int top,int right,int bottom){
        int h=source.length/w;
        left=Math.max(0,left);top=Math.max(0,top);
        right=Math.min(w,right);bottom=Math.min(h,bottom);
        double[] py=new double[6],pu=new double[6];
        double black=Quality.luma(paper[0]),span=Math.max(1,Quality.luma(paper[1])-black);
        for(int i=0;i<6;i++){
            py[i]=255*(Quality.luma(paper[i])-black)/span;
            pu[i]=green(paper[i]);
        }
        boolean[] interiors=SkipperHybrid.shadowInterior(source,w);
        Top shadow=new Top(),bands=new Top(),detail=new Top(),crush=new Top();
        double[] a=new double[CELLS*CELLS],b=new double[a.length],v=new double[a.length];
        for(int y=top;y+TILE<=bottom;y+=TILE){
            FrameTools.checkpoint(y-top);
            for(int x=left;x+TILE<=right;x+=TILE){
                int shadowN=0,spots=0,blackN=0,blackLost=0;
                double lo=255,hi=0,maxEdge=0,support=0,lost=0;
                for(int j=0;j<CELLS;j++)for(int i=0;i<CELLS;i++){
                    int k=j*CELLS+i,ay=0,au=0,low=255,high=0,blacks=0;
                    double by=0,bu=0;
                    for(int dy=0;dy<STEP;dy++)for(int dx=0;dx<STEP;dx++){
                        int at=(y+j*STEP+dy)*w+x+i*STEP+dx;
                        int c=source[at],l=Quality.luma(c),n=Vision.ink(raster,at);
                        ay+=l;au+=green(c);by+=py[n];bu+=pu[n];
                        low=Math.min(low,l);high=Math.max(high,l);
                        // As with rendering, don't call paper white in grayscale
                        // or next to a real highlight a defect.
                        if(interiors[at]&&x+i*STEP+dx>=left+3&&x+i*STEP+dx<right-3
                            &&y+j*STEP+dy>=top+3&&y+j*STEP+dy<bottom-3){
                            shadowN++;
                            if(n==1&&Vision.ink(raster,at-1)!=1&&Vision.ink(raster,at+1)!=1
                                &&Vision.ink(raster,at-w)!=1&&Vision.ink(raster,at+w)!=1)spots++;
                        }
                        if(n==0)blacks++;
                    }
                    a[k]=ay/16.;b[k]=by/16.;v[k]=(bu-au)/16.;
                    lo=Math.min(lo,a[k]);hi=Math.max(hi,a[k]);
                    if(high<80&&a[k]>=18&&a[k]<=55&&high-low>=4){
                        blackN++;if(blacks>=15)blackLost++;
                    }
                    for(int direction=0;direction<2;direction++){
                        if(direction==0?i==0:j==0)continue;
                        int last=k-(direction==0?1:CELLS);
                        double edge=a[k]-a[last],out=b[k]-b[last],wgt=Math.min(Math.abs(edge),45);
                        maxEdge=Math.max(maxEdge,Math.abs(edge));
                        if(wgt>=10){
                            support+=wgt;
                            lost+=wgt*unit(1-Math.copySign(1,edge)*out/(.8*Math.abs(edge)));
                        }
                    }
                }
                if(shadowN>=64)shadow.add(unit((spots/(double)shadowN-.008)/.10));
                if(blackN>=20)crush.add(unit((blackLost/(double)blackN-.30)/.70));
                if(support>=360)detail.add(lost/support);
                if(hi-lo<90&&maxEdge<=18)bands.add(unit(stripes(a,b,v)/17));
            }
        }
        return new double[]{shadow.value(),bands.value(),detail.value(),crush.value()};
    }

    // A row or column shared by many cells is more visible than individual dots.
    private static double stripes(double[] source,double[] print,double[] chroma){
        double max=0;
        for(int direction=0;direction<2;direction++){
            double lastY=0,lastC=0,sum=0;
            for(int i=0;i<CELLS;i++){
                double l=0,c=0;
                for(int j=0;j<CELLS;j++){
                    int k=direction==0?i*CELLS+j:j*CELLS+i;
                    l+=print[k]-source[k];c+=chroma[k];
                }
                if(i>0)sum+=Math.abs(l-lastY)+.25*Math.abs(c-lastC);
                lastY=l;lastC=c;
            }
            max=Math.max(max,sum/(CELLS*(CELLS-1)));
        }
        return max;
    }

    private static int green(int c){return (c>>8&255)-((c>>16&255)+(c&255))/2;}
    private static double unit(double n){return Math.max(0,Math.min(1,n));}

    // Mean of up to three worst supported regions; a single dot is not enough
    // to make a region eligible, and a problem can't disappear in a global mean.
    private static final class Top {
        double a,b,c;
        int n;
        void add(double v){
            n++;
            if(v>a){c=b;b=a;a=v;}else if(v>b){c=b;b=v;}else if(v>c)c=v;
        }
        double value(){return (a+b+c)/Math.max(1,Math.min(n,3));}
    }

    private AutoArtifacts(){}
}
