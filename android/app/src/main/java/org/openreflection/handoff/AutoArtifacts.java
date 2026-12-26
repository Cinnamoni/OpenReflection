// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Native-raster checks on source-selected windows, independent of draft rendering order. */
final class AutoArtifacts {
    private static final int TILE=48, STEP=4, CELLS=TILE/STEP;
    /** Source-only tile statistics, in the same traversal order as scoring. */
    static final class Prepared {
        final int[] source;
        final int width,left,top,right,bottom;
        final boolean[] interiors;
        final short[] sums,greens,redBlue;
        final byte[] lows,highs;
        final int[] shadows;
        Prepared(int[] source,int w,int left,int top,int right,int bottom){
            this.source=source;width=w;
            this.left=Math.max(0,left);this.top=Math.max(0,top);
            this.right=Math.min(w,right);this.bottom=Math.min(source.length/w,bottom);
            int tiles=Math.max(0,(this.right-this.left)/TILE)*Math.max(0,(this.bottom-this.top)/TILE);
            int cells=tiles*CELLS*CELLS;
            sums=new short[cells];greens=new short[cells];redBlue=new short[cells];lows=new byte[cells];highs=new byte[cells];
            shadows=new int[tiles];
            interiors=SkipperHybrid.shadowInterior(source,w);
            int cell=0,tile=0;
            for(int y=this.top;y+TILE<=this.bottom;y+=TILE){
                FrameTools.checkpoint(y-this.top);
                for(int x=this.left;x+TILE<=this.right;x+=TILE){
                    for(int j=0;j<CELLS;j++)for(int i=0;i<CELLS;i++){
                        int ay=0,au=0,rb=0,low=255,high=0;
                        for(int dy=0;dy<STEP;dy++)for(int dx=0;dx<STEP;dx++){
                            int xx=x+i*STEP+dx,yy=y+j*STEP+dy,at=yy*w+xx;
                            int c=source[at],l=Quality.luma(c);
                            ay+=l;au+=green(c);rb+=redBlue(c);low=Math.min(low,l);high=Math.max(high,l);
                            if(interiors[at]){
                                if(xx>=this.left+3&&xx<this.right-3&&yy>=this.top+3&&yy<this.bottom-3)shadows[tile]++;
                                else interiors[at]=false;
                            }
                        }
                        sums[cell]=(short)ay;greens[cell]=(short)au;redBlue[cell]=(short)rb;lows[cell]=(byte)low;highs[cell]=(byte)high;cell++;
                    }
                    tile++;
                }
            }
            FrameTools.checkpoint(0);
        }
        boolean matches(int[] pixels,int w,int l,int t,int r,int b){
            return source==pixels&&width==w&&left==Math.max(0,l)&&top==Math.max(0,t)
                &&right==Math.min(w,r)&&bottom==Math.min(pixels.length/w,b);
        }
    }
    static double[] measure(int[] source,byte[] raster,int[] paper,int w,int left,int top,int right,int bottom){
        int h=source.length/w;
        return measure(source,raster,paper,w,Math.max(0,left),Math.max(0,top),Math.min(w,right),Math.min(h,bottom),null);
    }
    static double[] measure(Prepared prepared,byte[] raster,int[] paper){
        return measure(prepared.source,raster,paper,prepared.width,prepared.left,prepared.top,prepared.right,prepared.bottom,prepared);
    }
    private static double[] measure(int[] source,byte[] raster,int[] paper,int w,int left,int top,int right,int bottom,Prepared prepared){
        return verify(source,raster,paper,w,left,top,right,bottom,prepared,false,false);
    }

    // Fifth channel is a native paper fidelity estimate. Legacy callers
    // retain the exact four risks, including their original reduction order.
    static double[] verify(int[] source,byte[] raster,int[] paper,int w,int left,int top,int right,int bottom,
            Prepared prepared,boolean fidelity,boolean parallel){
        left=Math.max(0,left);top=Math.max(0,top);
        right=Math.min(w,right);bottom=Math.min(source.length/w,bottom);
        if(prepared!=null&&!prepared.matches(source,w,left,top,right,bottom))throw new IllegalArgumentException("Stale crop");
        final int x0=left,y0=top,x1=right,y1=bottom;
        int count=Math.max(0,(bottom-top)/TILE),columns=Math.max(0,(right-left)/TILE);
        Row[] rows=new Row[count];
        double[] py=new double[6],pu=new double[6],pr=new double[6];
        double black=Quality.luma(paper[0]),span=Math.max(1,Quality.luma(paper[1])-black);
        for(int i=0;i<6;i++){
            py[i]=255*(Quality.luma(paper[i])-black)/span;
            pu[i]=green(paper[i]);pr[i]=redBlue(paper[i]);
        }
        boolean[] interiors=prepared==null?SkipperHybrid.shadowInterior(source,w):prepared.interiors;
        RenderWorkers.Range task=(lo,hi)->scan(rows,lo,hi,columns,source,raster,w,x0,y0,x1,y1,prepared,interiors,py,pu,pr,fidelity);
        if(parallel)RenderWorkers.ranges(count,(long)count*columns*TILE*TILE,task);
        else task.run(0,count);
        Row total=new Row();
        for(Row row:rows)total.merge(row);
        double[] risk={total.shadow.value(),total.bands.value(),total.detail.value(),total.crush.value()};
        if(!fidelity||total.weight==0)return risk;
        double loss=.9*total.loss/total.weight+.1*total.worst.value();
        return new double[]{risk[0],risk[1],risk[2],risk[3],100*Math.exp(-loss/95)};
    }

    private static final class Row{
        final Top shadow=new Top(),bands=new Top(),detail=new Top(),crush=new Top(),worst=new Top();
        double loss,weight;
        void merge(Row other){
            shadow.merge(other.shadow);bands.merge(other.bands);detail.merge(other.detail);
            crush.merge(other.crush);worst.merge(other.worst);
            loss+=other.loss;weight+=other.weight;
        }
    }
    private static int redBlue(int c){return (c>>16&255)-(c&255);}
    private static double loss(double[] y,double[] u,double[] v,int step){
        double sum=0;
        for(int j=0;j<CELLS;j+=step)for(int i=0;i<CELLS;i+=step){
            double a=0,b=0,c=0;
            for(int r=0;r<step;r++)for(int s=0;s<step;s++){
                int k=(j+r)*CELLS+i+s;
                a+=y[k];b+=u[k];c+=v[k];
            }
            sum+=.6*Math.abs(a)+.2*Math.abs(b)+.2*Math.abs(c);
        }
        return sum/(CELLS*CELLS);
    }
    private static void scan(Row[] rows,int start,int end,int columns,int[] source,byte[] raster,int w,
            int left,int top,int right,int bottom,Prepared prepared,boolean[] interiors,double[] py,double[] pu,double[] pr,boolean fidelity){
        double[] a=new double[CELLS*CELLS],b=new double[a.length],v=new double[a.length];
        int cell=start*columns*CELLS*CELLS,tile=start*columns;
        double[] u=new double[a.length],dyError=new double[a.length];
        for(int row=start;row<end;row++){
            int y=top+row*TILE;
            Row result=rows[row]=new Row();
            FrameTools.checkpoint(0);
            for(int x=left;x+TILE<=right;x+=TILE){
                int shadowN=prepared==null?0:prepared.shadows[tile++],spots=0,blackN=0,blackLost=0;
                double lo=255,hi=0,maxEdge=0,support=0,lost=0;
                for(int j=0;j<CELLS;j++)for(int i=0;i<CELLS;i++){
                    int k=j*CELLS+i,ay=0,au=0,rb=0,low=255,high=0,blacks=0;
                    if(prepared!=null){
                        ay=prepared.sums[cell];au=prepared.greens[cell];rb=prepared.redBlue[cell];
                        low=prepared.lows[cell]&255;high=prepared.highs[cell]&255;cell++;
                    }
                    double by=0,bu=0,br=0;
                    for(int dy=0;dy<STEP;dy++)for(int dx=0;dx<STEP;dx++){
                        int at=(y+j*STEP+dy)*w+x+i*STEP+dx;
                        int n=Vision.ink(raster,at);
                        by+=py[n];bu+=pu[n];br+=pr[n];
                        // As with rendering, don't call paper white in grayscale
                        // or next to a real highlight a defect.
                        boolean interior=interiors[at];
                        if(prepared==null){
                            int c=source[at],l=Quality.luma(c);
                            ay+=l;au+=green(c);rb+=redBlue(c);low=Math.min(low,l);high=Math.max(high,l);
                            interior=interior&&x+i*STEP+dx>=left+3&&x+i*STEP+dx<right-3
                                &&y+j*STEP+dy>=top+3&&y+j*STEP+dy<bottom-3;
                            if(interior)shadowN++;
                        }
                        if(n==1&&interior&&Vision.ink(raster,at-1)!=1&&Vision.ink(raster,at+1)!=1
                            &&Vision.ink(raster,at-w)!=1&&Vision.ink(raster,at+w)!=1)spots++;
                        if(n==0)blacks++;
                    }
                    a[k]=ay/16.;b[k]=by/16.;v[k]=(bu-au)/16.;
                    u[k]=(br-rb)/16.;dyError[k]=b[k]-a[k];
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
                if(fidelity){
                    // Integrate signed residuals before measuring magnitude: adjacent
                    // pigment errors can cancel at a coarser viewing scale.
                    double loss=.20*loss(dyError,u,v,1)+.55*loss(dyError,u,v,2)+.25*loss(dyError,u,v,4);
                    double weight=1+(.45*unit((90-hi)/60))+.35*unit((48-(hi-lo))/48);
                    result.loss+=loss*weight;result.weight+=weight;result.worst.add(loss);
                }
                if(shadowN>=64)result.shadow.add(unit((spots/(double)shadowN-.008)/.10));
                if(blackN>=20)result.crush.add(unit((blackLost/(double)blackN-.30)/.70));
                if(support>=360)result.detail.add(lost/support);
                if(hi-lo<90&&maxEdge<=18)result.bands.add(unit(stripes(a,b,v)/17));
            }
        }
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
        void merge(Top other){
            if(other.n>0)add(other.a);
            if(other.n>1)add(other.b);
            if(other.n>2)add(other.c);
        }
        double value(){return (a+b+c)/Math.max(1,Math.min(n,3));}
    }

    private AutoArtifacts(){}
}
