// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Compare the same visible crop across six-ink drafts. Relative estimate only. */
final class ProofScore {
    private static double slopeLoss(double a,double b){
        // Smooth transitions reveal small ripples. Strong edges tolerate
        // quantisation but lose points for reversals or missing contrast.
        return Math.min(1,Math.abs(a-b)/(36+Math.min(80,Math.abs(a))));
    }
    static double score(int[] source,int[] proof,int width,int left,int top,int right,int bottom){
        return metrics(source,proof,width,left,top,right,bottom)[0];
    }
    static double[] metrics(int[] source,int[] proof,int width,int left,int top,int right,int bottom){
        return compare(source,proof,null,null,PanelFidelity.Scene.GENERAL,width,left,top,right,bottom,null);
    }

    /** Source-only crop measurements and a lane-owned exact RGB conversion memo. */
    static final class Prepared {
        final int[] source;
        final int width,left,top,right,bottom,cols;
        final byte[] luma;
        final double[][] lab;
        // Quantized six-ink cell averages recur across drafts. Cache only exact
        // RGB keys; a collision replaces the entry, never approximates a colour.
        private final int[] labKeys=new int[4096];
        private final double[][] labValues=new double[labKeys.length][];
        double[] lab(int rgb){
            int key=rgb&0xffffff;
            int at=(key*0x9e3779b9)>>>20;
            double[] value=labValues[at];
            if(value==null||labKeys[at]!=key){
                value=Colour.lab(rgb);labKeys[at]=key;labValues[at]=value;
            }
            return value;
        }
        Prepared(int[] source,int width,int left,int top,int right,int bottom){
            this.source=source;this.width=width;
            this.left=Math.max(0,left);this.top=Math.max(0,top);
            this.right=Math.min(width,right);this.bottom=Math.min(source.length/width,bottom);
            if(this.right<=this.left||this.bottom<=this.top)throw new IllegalArgumentException("No visible image");
            cols=(this.right-this.left+3)/4;
            luma=new byte[source.length];
            lab=new double[cols*((this.bottom-this.top+3)/4)][];
            for(int y=this.top;y<this.bottom;y++){
                FrameTools.checkpoint(y-this.top);
                for(int x=this.left;x<this.right;x++){
                    int i=y*width+x;luma[i]=(byte)Quality.luma(source[i]);
                }
            }
            for(int y=this.top;y<this.bottom;y+=4){
                FrameTools.checkpoint(y-this.top);
                for(int x=this.left;x<this.right;x+=4){
                    int r=0,g=0,b=0,n=0;
                    for(int j=y;j<Math.min(y+4,this.bottom);j++)
                    for(int i=x;i<Math.min(x+4,this.right);i++){
                        int c=source[j*width+i];r+=c>>16&255;g+=c>>8&255;b+=c&255;n++;
                    }
                    lab[((y-this.top)/4)*cols+(x-this.left)/4]=Colour.lab(Ultra.rgb(r/n,g/n,b/n));
                }
            }
            FrameTools.checkpoint(0);
        }
        boolean matches(int[] pixels,int w,int l,int t,int r,int b){
            return source==pixels&&width==w&&left==Math.max(0,l)&&top==Math.max(0,t)
                &&right==Math.min(w,r)&&bottom==Math.min(pixels.length/w,b);
        }
        int luma(int index){return luma[index]&255;}
    }

    // Keep the structural and grain assessment on the raw dots. Compare the
    // simulated print to the same unedited crop, even with preview toggled off.
    static double[] autoMetrics(int[] source,byte[] raw,int[] inks,int width,
            int left,int top,int right,int bottom,int lamp,int distance,boolean ringlet){
        return autoMetrics(source,raw,inks,width,left,top,right,bottom,lamp,distance,ringlet,PanelFidelity.Scene.GENERAL);
    }
    static double[] autoMetrics(int[] source,byte[] raw,int[] inks,int width,
            int left,int top,int right,int bottom,int lamp,int distance,boolean ringlet,PanelFidelity.Scene scene){
        return autoMetrics(source,raw,inks,width,left,top,right,bottom,lamp,distance,ringlet,scene,new int[source.length]);
    }
    // One-shot/low-memory path needs no retained source analysis.
    static double[] autoMetrics(int[] source,byte[] raw,int[] inks,int width,
            int left,int top,int right,int bottom,int lamp,int distance,boolean ringlet,PanelFidelity.Scene scene,int[] display){
        Studio.unpack(raw,inks,display);
        LocalEdits.simulate(display,width,lamp,distance,ringlet);
        return compare(source,null,raw,display,scene,width,left,top,right,bottom,null);
    }
    static double[] autoMetrics(Prepared source,byte[] raw,int[] inks,int lamp,int distance,
            boolean ringlet,PanelFidelity.Scene scene,int[] display){
        Studio.unpack(raw,inks,display);
        LocalEdits.simulate(display,source.width,lamp,distance,ringlet);
        return compare(source.source,null,raw,display,scene,source.width,
            source.left,source.top,source.right,source.bottom,source);
    }

    private static int luma(int[] source,Prepared prepared,int i){
        return prepared==null?Quality.luma(source[i]):prepared.luma(i);
    }

    private static double[] compare(int[] source,int[] proof,byte[] packed,int[] display,PanelFidelity.Scene scene,int width,
            int left,int top,int right,int bottom,Prepared prepared){
        double panelError=0,chroma=0,missing=0;
        int height=source.length/width;
        left=Math.max(0,left);top=Math.max(0,top);
        right=Math.min(width,right);bottom=Math.min(height,bottom);
        if(right<=left||bottom<=top)throw new IllegalArgumentException("No visible image");
        int pixels=(right-left)*(bottom-top),pairs=0,features=0,flats=0;
        double error=0,structure=0,grain=0,slopes=0,damage=0,spots=0,coarse=0;
        int cols=(right-left+3)/4;
        PanelFidelity panel=display==null?null:new PanelFidelity(cols,(bottom-top+3)/4);
        double[] above=new double[cols],rendered=new double[cols];
        // Row-major 4 px cells allow slope comparisons across 16 px boundaries.
        for(int y=top;y<bottom;y+=16){
            FrameTools.checkpoint(y-top);
            double[] prev=new double[4],last=new double[4];
            for(int x=left;x<right;x+=16){
                double ma=0,mb=0,aa=0,bb=0,ab=0,red=0,green=0,blue=0;
                int area=0;
                for(int j=y;j<Math.min(y+16,bottom);j+=4)
                for(int i=x;i<Math.min(x+16,right);i+=4){
                    int ar=0,ag=0,az=0,br=0,bg=0,bz=0,count=0;
                    int pr=0,pg=0,pb=0,sum=0,squares=0;
                    int low=255,high=0,white=0,colour=0;
                    double noise=0;
                    for(int v=j;v<Math.min(j+4,bottom);v++)
                    for(int u=i;u<Math.min(i+4,right);u++){
                        int k=v*width+u,a=source[k],b=packed==null?proof[k]:Photo.palette[Vision.ink(packed,k)];
                        int r=a>>16&255,g=a>>8&255,z=a&255;
                        int R=b>>16&255,G=b>>8&255,Z=b&255;
                        ar+=r;ag+=g;az+=z;br+=R;bg+=G;bz+=Z;count++;
                        int l=prepared==null?Quality.luma(a):prepared.luma(k);
                        if(display!=null){
                            int ink=display[k];
                            int diff=Quality.luma(ink)-l;
                            sum+=diff;squares+=diff*diff;
                            pr+=ink>>16&255;pg+=ink>>8&255;pb+=ink&255;
                        }
                        noise+=(r-R)*(r-R)+(g-G)*(g-G)+(z-Z)*(z-Z);
                        if(panel!=null){
                            if(u>left){
                                int contrast=l-luma(source,prepared,k-1);
                                if(Math.abs(contrast)>=24)panel.edge(contrast,Quality.luma(display[k])-Quality.luma(display[k-1]));
                            }
                            if(v>top){
                                int contrast=l-luma(source,prepared,k-width);
                                if(Math.abs(contrast)>=24)panel.edge(contrast,Quality.luma(display[k])-Quality.luma(display[k-width]));
                            }
                        }
                        low=Math.min(low,l);high=Math.max(high,l);
                        if(R==255&&G==255&&Z==255)white++;
                        if(Cartoon.spread(R,G,Z)>120)colour++;
                        if((l<76||l>226)&&u>left&&u+1<right&&v>top&&v+1<bottom){
                            int sign=l<76?1:-1;
                            int dx=Math.min(sign*(luma(source,prepared,k-1)-l),sign*(luma(source,prepared,k+1)-l));
                            int dy=Math.min(sign*(luma(source,prepared,k-width)-l),sign*(luma(source,prepared,k+width)-l));
                            if(Math.max(dx,dy)>60){
                                features++;
                                damage+=Math.abs(l-Quality.luma(b))/255.;
                            }
                        }
                    }
                    int a=Ultra.rgb(ar/count,ag/count,az/count),b=Ultra.rgb(br/count,bg/count,bz/count);
                    // Measure mixed colour over a cell, not the saturation of individual ink dots.
                    double sourceRange=(Math.max(ar,Math.max(ag,az))-Math.min(ar,Math.min(ag,az)))/(255.0*count);
                    double proofRange=(Math.max(br,Math.max(bg,bz))-Math.min(br,Math.min(bg,bz)))/(255.0*count);
                    chroma+=count*proofRange;
                    missing+=count*Math.max(0,sourceRange-proofRange);
                    double[] original=prepared==null?Colour.lab(a):prepared.lab[((j-top)/4)*cols+(i-left)/4];
                    error+=count*Math.sqrt(Perceptual.distance(original,prepared==null?Colour.lab(b):prepared.lab(b)));
                    if(display!=null){
                        // Average over the same 4x4 cells so a pigment dot is
                        // compared as part of its visible colour mixture.
                        int print=Ultra.rgb(pr/count,pg/count,pb/count);
                        double[] simulated=prepared==null?Colour.lab(print):prepared.lab(print);
                        if(high-low<=14)panel.flatNoise(count,squares/(double)count-Math.pow(sum/(double)count,2));
                        panel.saturation(original,simulated,count);
                        double distance=Math.sqrt(Perceptual.distance(original,simulated));
                        panelError+=count*distance;
                        panel.cell((i-left)/4,(j-top)/4,a,print,count,distance);
                    }
                    double dr=(ar-br)/(double)count,dg=(ag-bg)/(double)count,dz=(az-bz)/(double)count;
                    red+=ar-br;green+=ag-bg;blue+=az-bz;
                    double l=Quality.luma(a),m=Quality.luma(b);
                    double residual=Math.sqrt(Math.max(0,noise/count-dr*dr-dg*dg-dz*dz)/3)/255;
                    boolean flat=high-low<=14;
                    // Midtones require more ink mixing than near-black or paper white.
                    double visibility=1-.2*Math.min(l,255-l)/127.5;
                    grain+=count*residual*visibility*(flat?1:.55);
                    if(flat){
                        flats+=count;
                        // Allow intended white coverage in pale fills.
                        int excess=Math.max(0,white-(Math.min(ar,Math.min(ag,az))+127)/255);
                        spots+=Math.min(count,excess+(SpectraRange.neutral(a)?colour:0));
                    }
                    int row=(j-y)/4,col=(i-left)/4;
                    if(i>left){slopes+=slopeLoss(l-prev[row],m-last[row]);pairs++;}
                    if(j>top){slopes+=slopeLoss(l-above[col],m-rendered[col]);pairs++;}
                    prev[row]=above[col]=l;last[row]=rendered[col]=m;
                    ma+=l*count;mb+=m*count;aa+=l*l*count;bb+=m*m*count;ab+=l*m*count;area+=count;
                }
                ma/=area;mb/=area;
                double similarity=(2*ma*mb+6.5025)*(2*(ab/area-ma*mb)+58.5225)/
                    ((ma*ma+mb*mb+6.5025)*(aa/area-ma*ma+bb/area-mb*mb+58.5225));
                structure+=area*Math.max(0,Math.min(1,similarity));
                coarse+=Math.sqrt((red*red+green*green+blue*blue)/3)/255;
            }
        }
        double fine=Math.exp(-4*error/pixels),tone=Math.exp(-4*coarse/pixels);
        double fidelity=.39*fine+.16*tone+.21*structure/pixels+
            .12*(1-grain/pixels)+.12*(1-slopes/Math.max(1,pairs));
        // Cap rare-feature influence so one bright pixel cannot decide a photo.
        double penalty=.14*damage/Math.max(features,pixels*.003)+.16*spots/Math.max(flats,pixels*.1);
        double score=100*Math.min(1,Math.max(0,fidelity-penalty-.18*missing/pixels));
        if(panel!=null)score=Math.max(0,.24*score+panel.points(Math.exp(-4*panelError/pixels),scene)-panel.penalty());
        double smooth=1-.65*grain/pixels-.25*slopes/Math.max(1,pairs)-.10*spots/Math.max(flats,pixels*.1);
        if(panel!=null)smooth=.75*smooth+.25*panel.gradientScore(smooth);
        // Retain the later comparison UI diagnostics without changing legacy ranking.
        if(panel!=null){
            double[] details=panel.autoCriteria(Math.exp(-4*panelError/pixels),structure/pixels,smooth,scene);
            return new double[]{score,smooth,chroma/pixels,details[0],details[1],details[2],details[3],details[4],details[5]};
        }
        return new double[]{score,smooth,chroma/pixels};
    }
}
