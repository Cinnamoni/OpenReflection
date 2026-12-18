package org.openreflection.handoff;

/** Rank drafts against the same unedited crop. Scores are relative estimates. */
final class ProofScore {
    static double score(int[] source,int[] proof,int width,int left,int top,int right,int bottom){
        int cells=0,windows=0;
        double error=0,structure=0,grain=0,detail=0,smoothness=0;
        int height=source.length/width;
        left=Math.max(0,left);top=Math.max(0,top);
        right=Math.min(width,right);bottom=Math.min(height,bottom);
        if(right<=left||bottom<=top)throw new IllegalArgumentException("No visible image");
        for(int y=top;y<bottom;y+=16){
            FrameTools.checkpoint(y-top);
            for(int x=left;x<right;x+=16){
                int n=0;
                double prev=0,prevProof=0;
                double ma=0,mb=0,aa=0,bb=0,ab=0;
                for(int j=y;j<Math.min(y+16,bottom);j+=4)
                for(int i=x;i<Math.min(x+16,right);i+=4){
                    int ar=0,ag=0,az=0,br=0,bg=0,bz=0,count=0;
                    double noise=0;
                    for(int v=j;v<Math.min(j+4,bottom);v++)
                    for(int u=i;u<Math.min(i+4,right);u++){
                        int a=source[v*width+u],b=proof[v*width+u];
                        int r=a>>16&255,g=a>>8&255,z=a&255;
                        int R=b>>16&255,G=b>>8&255,Z=b&255;
                        ar+=r;ag+=g;az+=z;br+=R;bg+=G;bz+=Z;count++;
                        noise+=(r-R)*(r-R)+(g-G)*(g-G)+(z-Z)*(z-Z);
                    }
                    int a=Ultra.rgb(ar/count,ag/count,az/count),b=Ultra.rgb(br/count,bg/count,bz/count);
                    error+=Math.sqrt(Perceptual.distance(Colour.lab(a),Colour.lab(b)));
                    double dr=(ar-br)/(double)count,dg=(ag-bg)/(double)count,dz=(az-bz)/(double)count;
                    grain+=Math.sqrt(Math.max(0,noise/count-dr*dr-dg*dg-dz*dz)/3)/255;
                    double l=Quality.luma(a),m=Quality.luma(b);
                    if(i>x){
                        double slope=l-prev,change=m-prevProof;
                        if(Math.abs(slope)>20)detail+=Math.min(1,Math.abs(slope-change)/100);
                        else smoothness+=Math.min(1,Math.abs(slope-change)/36);
                    }
                    prev=l;prevProof=m;
                    ma+=l;mb+=m;aa+=l*l;bb+=m*m;ab+=l*m;n++;
                }
                ma/=n;mb/=n;
                double similarity=(2*ma*mb+6.5025)*(2*(ab/n-ma*mb)+58.5225)/
                    ((ma*ma+mb*mb+6.5025)*(aa/n-ma*ma+bb/n-mb*mb+58.5225));
                structure+=Math.max(0,Math.min(1,similarity));windows++;cells+=n;
            }
        }
        return 100*(.55*Math.exp(-4*error/cells)+.24*structure/windows+.13*(1-grain/cells)+.08*(1-(detail+smoothness)/cells));
    }
}
