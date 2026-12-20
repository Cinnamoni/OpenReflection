package org.openreflection.handoff;

/** Shared local structure analysis for diffusion and fixed-grid screening. */
final class Regional {
    static byte[] raster(int[] p,int strength,int edge,boolean mono){
        return raster(p,strength,edge,mono,false);
    }

    static byte[] raster(int[] p,int strength,int edge,boolean mono,boolean anime){
        if(anime&&!mono&&strength>0)return calibrated(p,strength,edge,false,true,false);
        return render(p,strength,edge,mono,false,strength>0,anime,false);
    }

    static byte[] smart(int[] p,int strength,int edge,boolean mono,boolean anime,boolean ordered){
        return render(p,strength,edge,mono,ordered,!ordered&&strength>0,anime,true);
    }

    static byte[] seed(int[] p,int strength,int edge,boolean mono){
        return render(p,strength,edge,mono,false,false,false,false);
    }

    static byte[] ordered(int[] p,int strength,int edge,boolean mono){
        return render(p,strength,edge,mono,true,false,false,false);
    }

    static int screen(int target,int x,int y,int strength,boolean fine){
        int rank=fine?4*Render.bayer[(y&7)*8+(x&7)]+2:ScreenTone.rank(x,y);
        return InkScreen.pick(target,rank,strength,new int[6]);
    }

    // Valid proportions for the minimum-colour decomposition of a mapped RGB.
    // Exclude stray opposing pigments, especially black in light pastels.
    static int share(int target,int ink){
        int r=target>>16&255,g=target>>8&255,b=target&255;
        int low=Math.min(r,g),white=Math.min(low,b);
        switch(ink){
            case 0:return 255-Math.max(r,g)-b+white;
            case 1:return white;
            case 2:return low-white;
            case 3:return Math.max(0,r-g);
            case 4:return b-white;
            default:return Math.max(0,g-r);
        }
    }

    private static byte[] render(int[] p,int strength,int edge,boolean mono,boolean ordered,boolean adaptive,boolean anime,boolean smart){
        return render(p,strength,edge,mono,ordered,adaptive,anime,smart,null,false,DEFAULT_CUTOFF,DEFAULT_RECOVERY,false);
    }

    // Fade pale specular tones into paper white. A white target also
    // clears the incoming diffusion residual so dark dots cannot creep in.
    static int highlight(int c){
        int l=Quality.luma(c);
        if(l<=221)return c;
        int r=c>>16&255,g=c>>8&255,b=c&255;
        int span=Cartoon.spread(r,g,b);
        if(span>=32)return c;
        double lift=SpectraLooks.ramp((l-221)/20.)*SpectraLooks.ramp((32-span)/14.);
        return Ultra.rgb(r+(int)Math.round((255-r)*lift),
            g+(int)Math.round((255-g)*lift),b+(int)Math.round((255-b)*lift));
    }

    // Progressive blue-noise ranks. Fill the widest gaps, then remove the
    // densest points to rank the lower half. Wrap distances at tile edges.
    private static final class GrayNoise {
        static final int SIDE=64,N=SIDE*SIDE;
        static final float[] ranks=build();
        static float at(int x,int y){return ranks[(y&63)*SIDE+(x&63)];}

        static void update(float[] density,int i,int sign,float[] kernel){
            int k=0;
            for(int y=-5;y<=5;y++)for(int x=-5;x<=5;x++)
                density[((i/SIDE+y)&63)*SIDE+((i+x)&63)]+=sign*kernel[k++];
        }
        static int extremum(boolean[] used,float[] density,boolean cluster){
            int best=-1;
            for(int i=0;i<N;i++)if(used[i]==cluster&&
                (best<0||(cluster?density[i]>density[best]:density[i]<density[best])))best=i;
            return best;
        }
        static float[] build(){
            float[] kernel=new float[121],density=new float[N],rank=new float[N];
            int k=0;
            for(int y=-5;y<=5;y++)for(int x=-5;x<=5;x++)
                kernel[k++]=(float)Math.exp(-(x*x+y*y)/4.5);
            boolean[] used=new boolean[N];
            java.util.Random rng=new java.util.Random(719);
            for(int i=0;i<N;i++)density[i]=rng.nextFloat()*.0001f;
            // Relax a random seed before ranking both tails.
            for(int j=0;j<N/8;j++){
                int i;
                do{i=rng.nextInt(N);}while(used[i]);
                used[i]=true;update(density,i,1,kernel);
            }
            for(int j=0;j<N;j++){
                int a=extremum(used,density,true);
                used[a]=false;update(density,a,-1,kernel);
                int b=extremum(used,density,false);
                used[b]=true;update(density,b,1,kernel);
                if(a==b)break;
            }
            boolean[] seed=used.clone();
            float[] initial=density.clone();
            for(int j=N/8-1;j>=0;j--){
                int i=extremum(used,density,true);
                rank[i]=(j+.5f)/N;
                used[i]=false;update(density,i,-1,kernel);
            }
            for(int j=N/8;j<N;j++){
                int i=extremum(seed,initial,false);
                rank[i]=(j+.5f)/N;
                seed[i]=true;update(initial,i,1,kernel);
            }
            return rank;
        }
    }

    // Solve the two chroma axes using calibrated red and blue. A common
    // scale fits the available light and dark without changing their ratio.
    // Screen chroma independently and carry only luma error to nearby dots.
    private static int violetInk(int c,Panel inks,float[] rgb,int x,int y,int power,int range){
        int rg=(c>>16&255)-(c>>8&255),bg=(c&255)-(c>>8&255);
        int a=inks.component(3,0)-inks.component(3,1),b=inks.component(4,0)-inks.component(4,1);
        int d=inks.component(3,2)-inks.component(3,1),e=inks.component(4,2)-inks.component(4,1);
        float det=a*e-b*d;
        float red=Math.max(0,(rg*e-bg*b)/det),blue=Math.max(0,(bg*a-rg*d)/det);
        float ry=inkLuma(inks,3),by=inkLuma(inks,4),light=Quality.luma(c);
        float used=red*ry+blue*by,dark=255*(red+blue)-used;
        float scale=Math.min(1,power/100f)*Math.min(1,Math.min(light/Math.max(.001f,used),
            (255-light)/Math.max(.001f,dark)));
        // Reduce sparse black dots in light pastels, bounded to five luma units.
        float blackRoom=Math.max(0,255-light-dark*scale);
        float lift=(float)SpectraLooks.ramp((light-150)/65.)*Math.min(5,.4f*blackRoom);
        float value=(54*rgb[0]+183*rgb[1]+19*rgb[2])/256f+lift;
        rgb[0]=rgb[1]=rgb[2]=value;
        float rank=GrayNoise.at(y+7,39-x);
        if(rank<red*scale)return 3;
        if(rank<(red+blue)*scale)return 4;
        float noise=(GrayNoise.at(x,y)-.5f)*64f*Math.min(1,power/100f)*Math.max(0,1-range/24f);
        return value+noise>=127.5f?1:0;
    }

    private static float inkLuma(Panel inks,int n){
        return (54*inks.component(n,0)+183*inks.component(n,1)+19*inks.component(n,2))/256f;
    }

    // Project the tint onto the closest ink direction in the R-G, B-G plane.
    // Limit coverage by available light and dark so the remaining black and
    // white dots can still reproduce the target brightness.
    static int grayInk(int target,Panel inks,float rank,int fallback,float strength){
        int r=target>>16&255,g=target>>8&255,b=target&255;
        if(r==g&&g==b)return fallback;
        int best=fallback;
        float error=(r-g)*(r-g)+(b-g)*(b-g),coverage=0;
        for(int n=2;n<6;n++){
            int ir=inks.component(n,0),ig=inks.component(n,1),ib=inks.component(n,2);
            int a=ir-ig,d=ib-ig;
            float amount=((r-g)*a+(b-g)*d)/(float)Math.max(1,a*a+d*d);
            if(amount<=0)continue;
            int y=Quality.luma(target),inkY=(54*ir+183*ig+19*ib+128)>>8;
            amount=Math.min(amount,Math.min(y/(float)Math.max(1,inkY),(255-y)/(float)Math.max(1,255-inkY)));
            float u=r-g-amount*a,v=b-g-amount*d;
            if(u*u+v*v<error){
                error=u*u+v*v;best=n;coverage=amount;
            }
        }
        return rank<coverage*strength?best:fallback;
    }

    // Scale outgoing diffusion only. Ease back to full strength at the selected cutoff.
    static final int DEFAULT_RECOVERY=65;
    static final int DEFAULT_CUTOFF=64;
    static float shadowStrength(int luma,int cutoff){
        if(luma<=12)return .35f;
        if(luma>=cutoff)return 1f;
        float t=(luma-12)/(float)(cutoff-12);
        return .35f+.65f*t*t*(3-2*t);
    }

    static byte[] calibrated(int[] p,int strength,int edge,boolean smart,boolean anime,boolean ordered){
        return calibrated(p,strength,edge,smart,anime,ordered,DEFAULT_CUTOFF,DEFAULT_RECOVERY);
    }

    static byte[] calibrated(int[] p,int strength,int edge,boolean smart,boolean anime,boolean ordered,int cutoff){
        return calibrated(p,strength,edge,smart,anime,ordered,cutoff,DEFAULT_RECOVERY);
    }

    // Look for small variations inside warm surfaces. Reject large jumps
    // at hair and outlines so they cannot generate a bright fringe.
    static float portraitDetail(int[] src,int w,int x,int y,int l,int radius){
        if(x<radius||y<radius||x+radius>=w||y+radius>=src.length/w)return 0;
        int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255;
        if(r-g<8||r-g>106||Math.abs(g-b)>40||l<76||l>230)return 0;
        float mask=(float)(SpectraLooks.ramp((r-g-8)/22.)*(1-SpectraLooks.ramp((r-g-76)/30.))
            *(1-SpectraLooks.ramp((Math.abs(g-b)-15)/25.))
            *SpectraLooks.ramp((l-76)/42.)*(1-SpectraLooks.ramp((l-198)/32.)));
        float sum=0,total=0;
        for(int dy=-radius;dy<=radius;dy+=radius)for(int dx=-radius;dx<=radius;dx+=radius){
            if(dx==0&&dy==0)continue;
            int other=src[i+dy*w+dx];
            float weight=Math.min(1,(56-RegionalDetail.gap(c,other))/28f);
            if(weight<=0)continue;
            sum+=(l-Quality.luma(other))*weight;
            total+=weight;
        }
        if(total<4)return 0;
        float diff=sum/total;
        return mask*Math.signum(diff)*Math.min(8,Math.max(0,Math.abs(diff)-1)*.55f);
    }

    // Coherent contrast across a 5x5 window. Opposite sides cancel
    // unstructured noise. Ignore strong boundaries and deep black ink.
    static float shadowDetail(int[] src,int w,int x,int y,int l){
        if(l<=12||x<2||y<2||x+2>=w||y+2>=src.length/w)return 0;
        int dx=0,dy=0,sum=0,similar=0;
        for(int v=-2;v<=2;v++){
            int center=(y+v)*w+x;
            for(int u=-2;u<=2;u++){
                int delta=Quality.luma(src[center+u])-l;
                if(Math.abs(delta)>40)return 0;
                if(Math.abs(delta)<=3)similar++;
                sum+=delta;
                dx+=Integer.signum(u)*delta;
                dy+=Integer.signum(v)*delta;
            }
        }
        if(similar<3)return 0; // Reject isolated bright pixels.
        // Favour raised details so the troughs between them stay dark.
        float contrast=Math.max(-sum*.4f,Math.max(Math.abs(dx),Math.abs(dy))*.1f);
        float raised=Math.max(0f,Math.min(1f,.4f-sum*.02f));
        float t=Math.max(0f,Math.min(1f,(contrast-2f)/10f));
        return raised*t*t*(3-2*t)*Math.min(1f,(l-12)/8f);
    }

    static byte[] calibrated(int[] p,int strength,int edge,boolean smart,boolean anime,boolean ordered,int cutoff,int recovery){
        return calibrated(p,strength,edge,smart,anime,ordered,cutoff,recovery,false);
    }

    static byte[] calibrated(int[] p,int strength,int edge,boolean smart,boolean anime,boolean ordered,int cutoff,int recovery,boolean plus){
        return render(p,strength,edge,false,ordered,!ordered,anime,smart,Prism.base(),false,Math.max(16,Math.min(128,cutoff)),Math.max(0,Math.min(100,recovery)),plus&&!ordered);
    }

    static byte[] gradients(int[] p,int strength,int edge,boolean mono,boolean smart){
        return render(p,strength,edge,mono,false,true,false,smart,mono?null:Prism.base(),true,DEFAULT_CUTOFF,DEFAULT_RECOVERY,false);
    }

    static byte[] editor(int[] p,Look look,boolean plus){
        boolean ordered=look.mode==Look.ORDERED,mono=look.profile==Profile.MANGA;
        int detailEdge=look.dampingOff?look.detailEdge:look.edges();
        return render(p,look.strength,look.dampingOff?-1:look.edges(),mono,ordered,!ordered,
            look.profile==Profile.ANIME,look.smartStrength,mono?null:Prism.base(),false,
            Math.max(16,Math.min(128,look.shadowCutoff)),Math.max(0,Math.min(100,look.shadowRecovery)),
            plus&&!ordered&&!mono,detailEdge,!look.sharpeningOff);
    }

    private static byte[] render(int[] p,int strength,int edge,boolean mono,boolean ordered,boolean adaptive,boolean anime,boolean smart,Panel inks,boolean gradients,int cutoff,int recovery,boolean plus){
        return render(p,strength,edge,mono,ordered,adaptive,anime,smart,inks,gradients,cutoff,recovery,plus,Math.max(0,edge),true);
    }

    private static byte[] render(int[] p,int strength,int edge,boolean mono,boolean ordered,boolean adaptive,boolean anime,boolean smart,Panel inks,boolean gradients,int cutoff,int recovery,boolean plus,int detailEdge,boolean sharpen){
        // Negative requests a full bypass. Zero retains legacy contour protection.
        boolean damp=edge>=0;
        if(!damp)edge=0;
        boolean regional=inks!=null&&!ordered&&!gradients;
        float[] adjustedInk=new float[3];
        int w=FrameTools.width(p),h=p.length/w;
        int[] src=p.clone();
        if(gradients)RegionalDetail.gradients(p,src,w);
        else if(adaptive||ordered&&!mono&&strength>0){
            RegionalDetail.prepare(p,src,w,anime);
            if(adaptive&&anime&&w>=600)RegionalDetail.cells(src,w);
        }
        float[] weights=new float[Render.kernels[0].length/3];
        byte[] raw=new byte[p.length/2];
        float[] row=new float[(w+2)*3],next=row.clone();
        int[] rgb=new int[3],coverage=new int[6];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=src[i],l=Quality.luma(c);
                int a=Quality.luma(src[x==0?i:i-1]),b=Quality.luma(src[x==w-1?i:i+1]);
                int u=Quality.luma(src[y==0?i:i-w]),d=Quality.luma(src[y==h-1?i:i+w]);
                int range=Math.max(l,Math.max(Math.max(a,b),Math.max(u,d)))-Math.min(l,Math.min(Math.min(a,b),Math.min(u,d)));
                int r=c>>16&255,g=c>>8&255,bl=c&255;
                boolean warm=r>g+8&&r-g<80&&g>bl&&g-bl<60&&bl>42;
                boolean neutral=mono||Cartoon.spread(r,g,bl)<(l<45||l>208?19:10);
                boolean stroke=range>55&&(l<44||l>220);
                float detail=(l-(a+b+u+d)*.25f)*(range<7?0:warm?.08f:range>64?.16f:.38f);
                if(adaptive){
                    // Give detail more contrast only on real, non-skin edges.
                    float gain=warm?.08f:range<16?0:Math.min(1,(range-16)/44f)*(anime?.55f:.38f);
                    // Keep mid-contrast texture in foliage even at default edge
                    // protection. Leave flat gradients and hard lines alone.
                    float texture=!mono&&!anime&&!warm
                        ?Math.max(0,1-Math.abs(range-38)/26f)*.20f:0;
                    detail=(l-(a+b+u+d)*.25f)*(gain*detailEdge/100f+texture);
                    if(anime&&range>55&&(l<50||l>235)&&Cartoon.spread(r,g,bl)<25){
                        neutral=true;stroke=true;l=l<50?0:255;detail=0;
                    }
                }
                if(sharpen&&plus&&!stroke)detail+=portraitDetail(src,w,x,y,l,Math.max(1,w/200));
                detail=gradients||!sharpen?0:Math.max(-16,Math.min(16,detail));
                int target=inks!=null?(stroke&&anime&&neutral?Ultra.rgb(l,l,l):c):neutral?0xff000000|l*0x010101:SpectraRange.map(c);
                double violet=plus?Prism.violetWeight(target>>16&255,target>>8&255,target&255):0;
                if(regional){
                    int shine=highlight(target);
                    if(violet>0&&shine!=target){
                        // A pastel glint keeps its tint. True paper white still bypasses diffusion.
                        int delta=(int)Math.round((Quality.luma(shine)-Quality.luma(target))*(1-violet));
                        target=Ultra.rgb((target>>16&255)+delta,(target>>8&255)+delta,(target&255)+delta);
                    }else target=shine;
                }
                int power=smart?Reflective.strength(strength,l,range,warm,stroke,anime):strength;
                if(ordered){
                    // A single phase across the whole frame prevents visible
                    // seams when a gradient crosses a texture threshold.
                    float gain=Math.max(0,Math.min(1,(range-12)/32f));
                    int lift=Math.round(detail*gain*detailEdge/100f);
                    if(lift!=0){
                        int adjusted=Ultra.rgb((target>>16&255)+lift,(target>>8&255)+lift,(target&255)+lift);
                        target=inks==null?SpectraRange.map(adjusted):adjusted;
                    }
                    // Smart strength must not jump at a skin or luminance
                    // threshold within a smooth ramp.
                    int local=stroke?power*(100-edge)/100:strength+Math.round((power-strength)*gain);
                    int pick=inks==null?InkScreen.pick(target,ScreenTone.rank(x,y),local,coverage)
                        :InkModel.pick(target,ScreenTone.rank(x,y),local,coverage);
                    p[i]=Photo.palette[pick];
                    raw[i/2]|=(byte)(Photo.codes[pick]<<((i&1)==0?4:0));
                    continue;
                }
                int win;
                boolean grayResidual=false;
                if(inks!=null){
                    // Already mapped once by Look. Use the same ink coordinates
                    // as Automatic for both quantization and the residual.
                    int key=0;
                    // Break repeating diffusion cycles in smooth fills. Perturb
                    // the decision only, keeping the calibrated residual intact.
                    float jitter=0;
                    if(!gradients&&range<20&&power>0){
                        int hash=x*0x1f123bb5+y*0x5f356495;
                        hash=(hash^(hash>>>16))*0x7feb352d;
                        hash=(hash^(hash>>>15))*0x846ca68b;
                        hash^=hash>>>16;
                        jitter=((hash&255)-(hash>>>24))*(16f/255)*((20-range)/20f)*Math.min(1,power/100f);
                    }
                    float grey=0;
                    for(int k=0;k<3;k++){
                        float v=(target>>(16-8*k)&255)+detail+row[q+k];
                        adjustedInk[k]=Math.max(0,Math.min(255,v));
                        key=(key<<6)|(Render.clip((int)(adjustedInk[k]+jitter))>>2);
                    }
                    int spread=Cartoon.spread(target>>16&255,target>>8&255,target&255);
                    float mix=regional?(float)SpectraLooks.ramp((spread-8)/16.):1f;
                    boolean gray=regional?mix<1&&GrayNoise.at(x+19,y+31)>=mix:SpectraRange.neutral(target);
                    if(violet>0&&power>0&&GrayNoise.at(x+11,y+47)<violet){
                        grayResidual=true;
                        win=violetInk(target,inks,adjustedInk,x,y,power,range);
                    }else if(gray){
                        grayResidual=regional;
                        grey=(54*adjustedInk[0]+183*adjustedInk[1]+19*adjustedInk[2])/256f;
                        if(target==-1||target==0xff000000)grey=target&255;
                        adjustedInk[0]=adjustedInk[1]=adjustedInk[2]=grey;
                        float amount=Math.min(1,power/100f);
                        float noise=regional?(GrayNoise.at(x,y)-.5f)*64f*amount*Math.max(0,1-range/24f):0;
                        win=grey+noise>=127.5f?1:0;
                        if(regional&&spread>0)
                            win=grayInk(target,inks,GrayNoise.at(y+7,39-x),win,amount);
                    }else{
                        win=inks.choose(key);
                        // Keep opposing pigments out of clean anime fills.
                        if(anime&&range<36&&share(SpectraRange.map(c),win)==0){
                            int hull=SpectraRange.map(c);
                            float best=Float.MAX_VALUE;
                            for(int n=0;n<6;n++)if(share(hull,n)>0){
                                float dr=adjustedInk[0]-inks.component(n,0);
                                float dg=adjustedInk[1]-inks.component(n,1);
                                float db=adjustedInk[2]-inks.component(n,2);
                                float score=3*dr*dr+5*dg*dg+2*db*db;
                                if(score<best){best=score;win=n;}
                            }
                        }
                    }
                }else{
                    // Back off near white/black without applying a second calibration.
                    int endpoint=neutral?Math.min(l,255-l):255-Math.max(share(target,1),share(target,0));
                    float smooth=Math.max(0,1-range/42f);
                    float incoming=damp&&stroke?.18f:1f-.15f*smooth*Math.max(0,1-endpoint/29f);
                    boolean coherent=(!warm||r-bl>=36)&&!neutral&&range<24&&strength>=70;
                    if(warm&&r-bl<36)incoming*=1-(adaptive?.05f:.025f)*smooth*Math.min(1,endpoint/36f);
                    float mean=(row[q]+row[q+1]+row[q+2])/3;
                    for(int k=0;k<3;k++){
                        float error=neutral?mean:warm&&!coherent?.7f*row[q+k]+.3f*mean:row[q+k];
                        int adjusted=Math.round((target>>(16-8*k)&255)+detail+incoming*error);
                        rgb[k]=coherent?Math.max(-128,Math.min(383,adjusted)):Render.clip(adjusted);
                    }
                    // Spread close choices evenly in flat areas. Fade the bias at edges.
                    float bias=smooth*(Render.bayer[(y&7)*8+(x&7)]-32)*12*power/100;
                    // Reduce grid imprint in soft colour gradients without
                    // disturbing the diffusion weights or neutral screens.
                    if(adaptive&&!mono&&!anime&&!neutral&&!warm){
                        // Saturated mixes rely on regular spacing for accurate coverage.
                        float muted=Math.max(0,Math.min(1,(72-Cartoon.spread(r,g,bl))/36f));
                        bias*=1-.30f*smooth*muted;
                    }
                    // Use the same lower-contrast ink support as ordered screening,
                    // but still distribute residuals through the diffusion kernel.
                    // Keep subtle warm gradients and neutral ramps on their own paths.
                    boolean protect=adaptive&&!neutral&&strength>=70&&(!warm||r-bl>=36);
                    boolean soften=protect&&range<36&&Cartoon.spread(r,g,bl)>12;
                    if(soften)InkScreen.separate(target,coverage);
                    win=0;
                    int best=Integer.MAX_VALUE;
                    for(int j=0;j<(neutral?2:6);j++){
                        int area=soften?coverage[j]:share(target,j);
                        if((soften&&area==0)||(coherent&&area<=(endpoint<90?8:2)))continue;
                        int ink=Photo.palette[j],dr=rgb[0]-(ink>>16&255),dg=rgb[1]-(ink>>8&255),db=rgb[2]-(ink&255);
                        int score=3*dr*dr+4*dg*dg+2*db*db;
                        if(warm&&(j==4||j==5))score+=14000;
                        score+=(int)(bias*Quality.luma(ink));
                        if(protect){
                            // Penalise rare, high-contrast inks in smooth mixtures.
                            int contrast=Quality.luma(ink)-l;
                            float rarity=Math.max(0,1-area/48f);
                            score+=(int)(smooth*rarity*contrast*contrast*(anime?.55f:.25f));
                            if(anime&&range<36&&area==0)continue;
                            if(soften)score+=(int)(smooth*contrast*contrast*(warm?.15f:.9f));
                        }
                        if(score<best){best=score;win=j;}
                    }
                    if(!neutral)win=SpectraRange.constrain(target,rgb,win);
                }
                int color=p[i]=Photo.palette[win];
                raw[i/2]|=(byte)(Photo.codes[win]<<((i&1)==0?4:0));
                int[] kernel=Render.kernels[0];
                float total=0,original=0;
                for(int j=0;j<kernel.length;j+=3){
                    weights[j/3]=0;
                    int dx=dir*kernel[j],dy=kernel[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    int other=src[i+dy*w+dx];
                    int jump=Math.max(Math.abs(r-(other>>16&255)),Math.max(Math.abs(g-(other>>8&255)),Math.abs(bl-(other&255))));
                    float gate=!damp?1:1-Math.min(1,Math.max(0,jump-12)/68f)*(.55f+.0045f*edge);
                    original+=kernel[j+2]*gate;
                    // Redirect the residual along similar colours, including
                    // isoluminant contours. Never amplify across a hard seam.
                    if(adaptive&&damp){
                        float similarity=1-Math.min(1,Math.max(0,jump-6)/(anime?34f:60f));
                        gate*=similarity;
                    }
                    total+=kernel[j+2]*gate;
                    weights[j/3]=gate;
                }
                // Tint coverage is already screened. Diffuse only its luma
                // error to avoid sending the opposite tint to the next dot.
                if(grayResidual&&win>1){
                    float inkY=(54*inks.component(win,0)+183*inks.component(win,1)+19*inks.component(win,2))/256f;
                    for(int k=0;k<3;k++)adjustedInk[k]+=inks.component(win,k)-inkY;
                }
                float diffusionPower=power;
                if(regional){
                    float scale=shadowStrength(l,cutoff);
                    if(recovery>0&&!stroke&&l>12&&l<cutoff&&range>0)
                        scale+=(1f-scale)*shadowDetail(src,w,x,y,l)*(recovery*.01f);
                    diffusionPower=power*scale;
                }
                float redirect=adaptive&&total>0?Math.min(1.6f,original/total):1;
                for(int j=0;j<kernel.length;j+=3){
                    if(weights[j/3]==0)continue;
                    int dx=dir*kernel[j],dy=kernel[j+1];
                    float weight=kernel[j+2]*diffusionPower*weights[j/3]*redirect*(damp&&stroke?.3f:1f)/1600f;
                    float[] dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=weight*(inks==null?rgb[k]-(color>>(16-8*k)&255):adjustedInk[k]-inks.component(win,k));
                }
            }
            float[] tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
        }
        if(adaptive&&strength>=70&&w>=600)
            RegionalDetail.balance(p,src,raw,w,w==600?8:16);
        return raw;
    }
}
