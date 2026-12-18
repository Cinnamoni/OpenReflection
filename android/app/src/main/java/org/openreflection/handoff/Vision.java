// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Spatial error model for Perceptual. Input RGB has already passed the selected LUT.
 * Measured reflectance affects grain cost only, never the target transformation. */
final class Vision {
    final double[][] grain=new double[6][6];
    final double[] light=new double[5],colour=new double[5];
    final double near;
    final int[] steps={1,-1,0,0};

    Vision(int setting,int[] inks,int width){
        int cm=new int[]{30,60,100,200}[setting];
        // Heuristic two-arcminute integration radius at 2000 diagonal pixels.
        double pitch=13.3*2.54/2000;
        double radius=cm*Math.tan(Math.PI/5400)/pitch;
        near=1/(1+radius*.4);
        for(int k=0;k<5;k++){
            double side=2<<k;
            light[k]=1/(1+square(radius/side));
            colour[k]=1.4/(1+square(2*radius/side));
        }
        steps[2]=width;steps[3]=-width;
        if(inks==null||inks.length<6||Quality.luma(inks[1])-Quality.luma(inks[0])<40)inks=Studio.PAPER;
        for(int a=0;a<6;a++)for(int b=a+1;b<6;b++){
            double[] x=Colour.lab(inks[a]),y=Colour.lab(inks[b]);
            double cost=0;
            for(int t=2;t<=6;t+=2){
                double[] m=Colour.lab(Ultra.rgb(LabSheet.mix(inks,a,b,b,8-t,t,0,16),
                    LabSheet.mix(inks,a,b,b,8-t,t,0,8),LabSheet.mix(inks,a,b,b,8-t,t,0,0)));
                cost+=((8-t)*contrast(x,m)+t*contrast(y,m))/24;
            }
            grain[a][b]=grain[b][a]=cost;
        }
    }
    static double square(double v){return v*v;}
    static double contrast(double[] x,double[] y){
        return square(x[0]-y[0])+.35*(square(x[1]-y[1])+square(x[2]-y[2]));
    }
    static int ink(byte[] raw,int i){
        int code=(raw[i/2]>>((1-i%2)*4))&15;
        return code>=5?code-1:code;
    }
    static void put(int[] p,byte[] raw,int i,int j){
        int shift=(1-i%2)*4;
        raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[j]<<shift));
        p[i]=Photo.palette[j];
    }
    // Discourage long runs, repeated diagonals and tight clusters of minority ink.
    static int pattern(int[] p,int i,int w,int c){
        int n=0;
        for(int d=1;d<=w+1;d=d==1?w-1:d+1){
            if(p[i-d]==c&&p[i+d]==c)n+=2;
            if(p[i-d]==c&&p[i-2*d]==c)n++;
            if(p[i+d]==c&&p[i+2*d]==c)n++;
        }
        return n;
    }

    // Signed residuals in luma and two opponent channels. Each move updates
    // the affected cells immediately so subsequent proposals see the new image.
    static final class Level {
        final int shift,stride;
        final float[] errors;
        final double l,c;
        Level(int w,int h,int k,Vision model){
            shift=k+1;
            int side=1<<shift;
            stride=(w+side-1)/side;
            errors=new float[3*stride*((h+side-1)/side)];
            l=model.light[k]/(side*side);
            c=model.colour[k]/(side*side);
        }
        int index(int x,int y){return 3*((y>>shift)*stride+(x>>shift));}
        void add(int q,int r,int g,int b){
            errors[q]+=(54*r+183*g+19*b)/256f;
            errors[q+1]+=(r-g)*.5f;
            errors[q+2]+=(2*b-r-g)*.25f;
        }
        double cost(int q,double y,double a,double b){
            return l*y*(2*errors[q]+y)+c*(a*(2*errors[q+1]+a)+b*(2*errors[q+2]+b));
        }
    }
    void refine(int[] p,int[] target,byte[] raw,int w,int edge,boolean mono){
        int h=p.length/w;
        Level[] levels=new Level[w==1200?5:3];
        for(int k=0;k<levels.length;k++)levels[k]=new Level(w,h,k,this);
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            for(int x=0;x<w;x++){
                int i=y*w+x,t=target[i],s=p[i];
                t=mono?0xff000000|Quality.luma(t)*0x010101:SpectraRange.map(t);
                int r=(s>>16&255)-(t>>16&255),g=(s>>8&255)-(t>>8&255),b=(s&255)-(t&255);
                for(Level level:levels)level.add(level.index(x,y),r,g,b);
            }
        }
        // Deterministic sparse search. Neighbour swaps preserve pigment ratios.
        for(int y=3;y<h-3;y++){
            FrameTools.checkpoint(y);
            for(int x=3+((y*1103515245>>>16)&1);x<w-3;x+=2){
                int i=y*w+x,t=target[i],l=Quality.luma(t);
                if(l<15||l>242)continue;
                int range=0;
                for(int d:steps)range=Math.max(range,RegionalDetail.gap(t,target[i+d]));
                if(range>54-edge/3)continue;
                int old=ink(raw,i),mapped=mono?0xff000000|l*0x010101:SpectraRange.map(t);
                boolean neutral=mono||Cartoon.spread(t>>16&255,t>>8&255,t&255)<(l<45||l>208?19:10);
                int best=old,partner=i;
                double low=0;
                int runs=pattern(p,i,w,p[i]);
                for(int n=-4;n<(range>=12? (neutral?2:6):0);n++){
                    int j=n<0?i+steps[n+4]:i;
                    int pick=n<0?ink(raw,j):n;
                    if(pick==old||neutral&&pick>1||!neutral&&Regional.share(mapped,pick)<=2)continue;
                    if(n<0){
                        if(RegionalDetail.gap(t,target[j])>5)continue;
                        int other=target[j],lum=Quality.luma(other);
                        if(lum<15||lum>242||(!mono&&old>1&&Cartoon.spread(other>>16&255,other>>8&255,other&255)<19))continue;
                        boolean locked=false;
                        for(int d:steps)if(RegionalDetail.gap(other,target[j+d])>54-edge/3)locked=true;
                        if(locked)continue;
                    }
                    int a=p[i],b=Photo.palette[pick];
                    int dr=(b>>16&255)-(a>>16&255),dg=(b>>8&255)-(a>>8&255),db=(b&255)-(a&255);
                    double dy=(54*dr+183*dg+19*db)/256.,du=(dr-dg)*.5,dv=(2*db-dr-dg)*.25;
                    double loss=n<0?100:2200+near*grain[old][pick]*16000;
                    for(Level level:levels){
                        int q=level.index(x,y);
                        if(n<0){
                            int z=level.index(x+(j-i)%w,y+(j-i)/w);
                            if(q==z)continue;
                            loss+=level.cost(z,-dy,-du,-dv);
                        }
                        loss+=level.cost(q,dy,du,dv);
                    }
                    int change=pattern(p,i,w,b)-runs;
                    if(n<0){
                        int before=pattern(p,j,w,b);
                        p[i]=b;p[j]=a;
                        change=pattern(p,i,w,b)+pattern(p,j,w,a)-runs-before;
                        p[i]=a;p[j]=b;
                    }
                    loss+=near*(70+600*grain[old][pick])*change;
                    if(loss<low){low=loss;best=pick;partner=j;}
                }
                if(best==old)continue;
                int a=p[i],b=Photo.palette[best];
                int r=(b>>16&255)-(a>>16&255),g=(b>>8&255)-(a>>8&255),blue=(b&255)-(a&255);
                for(Level level:levels){
                    level.add(level.index(x,y),r,g,blue);
                    if(partner!=i)level.add(level.index(x+(partner-i)%w,y+(partner-i)/w),-r,-g,-blue);
                }
                put(p,raw,i,best);
                if(partner!=i)put(p,raw,partner,old);
            }
        }
    }
}
