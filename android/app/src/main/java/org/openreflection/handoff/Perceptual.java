package org.openreflection.handoff;

/** Local OKLab search over six pigments. All inputs are already calibrated. */
final class Perceptual {
    // A 4x4 patch of binary RGB pigments has only seventeen possible sums per channel.
    private static final double[][] mixtures=new double[4913][], targets=new double[32768][];
    private static final int[] increments={0,307,306,289,1,17};
    static {
        for(int i=0;i<4913;i++)mixtures[i]=Colour.lab(Ultra.rgb((i/289)*255/16,(i/17%17)*255/16,(i%17)*255/16));
        for(int i=0;i<32768;i++)targets[i]=Colour.lab(Ultra.rgb((i>>10)*255/31,(i>>5&31)*255/31,(i&31)*255/31));
    }
    static double distance(double[] a,double[] b){
        double l=a[0]-b[0],u=a[1]-b[1],v=a[2]-b[2];
        // Cross product emphasises hue errors in saturated mixtures.
        double hue=a[1]*b[2]-a[2]*b[1];
        return l*l+1.35*(u*u+v*v)+6*hue*hue;
    }
    static int colourCost(int ink,int r,int g,int b){
        int c=Photo.palette[ink],x=r-(c>>16&255),y=g-(c>>8&255),z=b-(c&255);
        return x*x+y*y+z*z;
    }
    static byte[] raster(int[] p,int strength,int edge,boolean mono){
        return raster(p,strength,edge,mono,1,Studio.PAPER);
    }
    static byte[] raster(int[] p,int strength,int edge,boolean mono,int distance,int[] paper){
        int[] target=p.clone();
        byte[] raw=Regional.seed(p,strength,edge,mono);
        if(strength==0)return raw;
        int w=FrameTools.width(p),h=p.length/w;
        Vision model=new Vision(distance,paper,w);
        // Windows overlap by half their width. Each dot affects four windows.
        int stride=w/2;
        int[] sums=new int[stride*(h/2)];
        double[][] aims=new double[sums.length][];
        for(int y=0;y<=h-4;y+=2){
            FrameTools.checkpoint(y);
            for(int x=0;x<=w-4;x+=2){
                int idx=y/2*stride+x/2,sr=0,sg=0,sb=0,total=0;
                for(int dy=0;dy<4;dy++)for(int dx=0;dx<4;dx++){
                    int j=(y+dy)*w+x+dx,t=target[j],z=p[j];
                    sr+=t>>16&255;sg+=t>>8&255;sb+=t&255;
                    total+=(z>>16&1)*289+(z>>8&1)*17+(z&1);
                }
                if(mono)sr=sg=sb=(54*sr+183*sg+19*sb)/256;
                int rgb=SpectraRange.map(Ultra.rgb(sr/16,sg/16,sb/16));
                aims[idx]=targets[(rgb>>9&31744)|(rgb>>6&992)|(rgb>>3&31)];
                sums[idx]=total;
            }
        }
        int[] blocks=new int[4];
        for(int y=2;y<h-2;y++){
            FrameTools.checkpoint(y);
            for(int x=2;x<w-2;x++){
                int i=y*w+x,c=target[i],l=Quality.luma(c);
                if(l<15||l>242)continue;
                int r=c>>16&255,g=c>>8&255,b=c&255;
                int contrast=0;
                for(int dy=-w;dy<=w;dy+=w)for(int dx=-1;dx<=1;dx++){
                    int t=target[i+dy+dx];
                    contrast=Math.max(contrast,Math.max(Math.abs(r-(t>>16&255)),
                        Math.max(Math.abs(g-(t>>8&255)),Math.abs(b-(t&255)))));
                }
                // Keep the seed in uniform fills. Re-optimising identical overlapping
                // windows creates isolated substitutions with no detail to recover.
                boolean softWarm=contrast<14&&r>g&&g>b&&r-b<36;
                if(contrast==0||softWarm||contrast>78-edge/2)continue;
                boolean neutral=mono||Cartoon.spread(r,g,b)<(l<45||l>208?19:10);
                int mapped=neutral?0xff000000|l*0x010101:SpectraRange.map(c);
                int old=(raw[i/2]>>((i&1)==0?4:0))&15;
                old=old==6?5:old==5?4:old;
                int k=y/2*stride+x/2;
                blocks[0]=k;blocks[1]=k-1;blocks[2]=k-stride;blocks[3]=k-stride-1;
                int pick=old;
                double best=Double.MAX_VALUE;
                for(int j=0;j<(neutral?2:6);j++){
                    int delta=increments[j]-increments[old];
                    double loss=0;
                    for(int block:blocks)loss+=distance(aims[block],mixtures[sums[block]+delta]);
                    if(!mono)loss+=colourCost(j,r,g,b)*1.1e-8;
                    if(!mono){
                        double grain=0;
                        for(int d:model.steps)grain+=model.grain[j][Vision.ink(raw,i+d)];
                        loss+=model.near*.0015*grain;
                    }
                    if(j!=old){
                        int share=Regional.share(mapped,j);
                        if(contrast<24&&share==0)continue;
                        loss+=.0006+(100-strength)*.00012+
                            Math.max(0,1-contrast/24.)*(.0015+.007*Math.max(0,1-share/32.));
                    }
                    if(loss<best){best=loss;pick=j;}
                }
                if(pick!=old)for(int block:blocks)sums[block]+=increments[pick]-increments[old];
                if(pick==old)continue;
                int shift=(i&1)==0?4:0;
                raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[pick]<<shift));
                p[i]=Photo.palette[pick];
            }
        }
        if(w>=600&&strength>=70)model.refine(p,target,raw,w,edge,mono);
        return raw;
    }
}
