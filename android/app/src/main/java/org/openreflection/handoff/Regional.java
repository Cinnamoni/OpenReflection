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
        return render(p,strength,edge,mono,ordered,adaptive,anime,smart,null,false,DEFAULT_CUTOFF,0,0);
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

    // Scale outgoing diffusion only. Ease back to full strength at the selected cutoff.
    static final int DEFAULT_CUTOFF=64;
    static float shadowStrength(int luma,int cutoff){
        if(luma<=12)return .35f;
        if(luma>=cutoff)return 1f;
        float t=(luma-12)/(float)(cutoff-12);
        return .35f+.65f*t*t*(3-2*t);
    }

    static byte[] calibrated(int[] p,int strength,int edge,boolean smart,boolean anime,boolean ordered){
        return calibrated(p,strength,edge,smart,anime,ordered,DEFAULT_CUTOFF);
    }

    static byte[] calibrated(int[] p,int strength,int edge,boolean smart,boolean anime,boolean ordered,int cutoff){
        return calibrated(p,strength,edge,smart,anime,ordered,cutoff,0,0);
    }

    static byte[] calibrated(int[] p,int strength,int edge,boolean smart,boolean anime,boolean ordered,int cutoff,int penalty,int suppression){
        return render(p,strength,edge,false,ordered,!ordered,anime,smart,Prism.base(),false,
            Math.max(16,Math.min(128,cutoff)),Math.max(0,Math.min(100,penalty)),Math.max(0,Math.min(100,suppression)));
    }

    static float shadowMask(float scale){
        return Math.min(1f,(1f-scale)/.65f);
    }

    static int decisionKey(float[] ink,float offset){
        int key=0;
        for(int k=0;k<3;k++)key=(key<<6)|(Render.clip((int)(ink[k]+offset))>>2);
        return key;
    }

    static byte[] gradients(int[] p,int strength,int edge,boolean mono,boolean smart){
        return render(p,strength,edge,mono,false,true,false,smart,mono?null:Prism.base(),true,DEFAULT_CUTOFF,0,0);
    }

    private static byte[] render(int[] p,int strength,int edge,boolean mono,boolean ordered,boolean adaptive,boolean anime,boolean smart,Panel inks,boolean gradients,int cutoff,int penalty,int suppression){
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
                    detail=(l-(a+b+u+d)*.25f)*(gain*edge/100f+texture);
                    if(anime&&range>55&&(l<50||l>235)&&Cartoon.spread(r,g,bl)<25){
                        neutral=true;stroke=true;l=l<50?0:255;detail=0;
                    }
                }
                detail=gradients?0:Math.max(-16,Math.min(16,detail));
                int target=inks!=null?(stroke&&anime&&neutral?Ultra.rgb(l,l,l):c):neutral?0xff000000|l*0x010101:SpectraRange.map(c);
                if(regional)target=highlight(target);
                int power=smart?Reflective.strength(strength,l,range,warm,stroke,anime):strength;
                if(ordered){
                    // A single phase across the whole frame prevents visible
                    // seams when a gradient crosses a texture threshold.
                    float gain=Math.max(0,Math.min(1,(range-12)/32f));
                    int lift=Math.round(detail*gain*edge/100f);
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
                float scale=regional?shadowStrength(l,cutoff):1f;
                int win;
                if(inks!=null){
                    // Already mapped once by Look. Use the same ink coordinates
                    // as Automatic for both quantization and the residual.
                    float shadow=shadowMask(scale);
                    // At maximum, require 48 extra luma levels to select white.
                    float bias=shadow*penalty*.48f;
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
                    jitter*=1f-shadow*suppression/100f;
                    float grey=0;
                    for(int k=0;k<3;k++){
                        float v=(target>>(16-8*k)&255)+detail+row[q+k];
                        adjustedInk[k]=Math.max(0,Math.min(255,v));
                    }
                    if(SpectraRange.neutral(target)){
                        grey=(54*adjustedInk[0]+183*adjustedInk[1]+19*adjustedInk[2])/256f;
                        if(target==-1||target==0xff000000)grey=target&255;
                        adjustedInk[0]=adjustedInk[1]=adjustedInk[2]=grey;
                        win=grey>=127.5f+bias?1:0;
                    }else{
                        win=inks.choose(decisionKey(adjustedInk,jitter));
                        // Recheck only white candidates. Keep the residual unbiased.
                        if(win==1&&bias>0)win=inks.choose(decisionKey(adjustedInk,jitter-bias));
                        // Keep opposing pigments out of clean anime fills.
                        if(anime&&range<36&&share(SpectraRange.map(c),win)==0){
                            int hull=SpectraRange.map(c);
                            float best=Float.MAX_VALUE;
                            for(int n=0;n<6;n++)if(share(hull,n)>0){
                                float dr=adjustedInk[0]-inks.component(n,0);
                                float dg=adjustedInk[1]-inks.component(n,1);
                                float db=adjustedInk[2]-inks.component(n,2);
                                float score=3*dr*dr+5*dg*dg+2*db*db;
                                if(n==1)score+=5100f*bias;
                                if(score<best){best=score;win=n;}
                            }
                        }
                    }
                }else{
                    // Back off near white/black without applying a second calibration.
                    int endpoint=neutral?Math.min(l,255-l):255-Math.max(share(target,1),share(target,0));
                    float smooth=Math.max(0,1-range/42f);
                    float incoming=stroke?.18f:1f-.15f*smooth*Math.max(0,1-endpoint/29f);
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
                    float gate=1-Math.min(1,Math.max(0,jump-12)/68f)*(.55f+.0045f*edge);
                    original+=kernel[j+2]*gate;
                    // Redirect the residual along similar colours, including
                    // isoluminant contours. Never amplify across a hard seam.
                    if(adaptive){
                        float similarity=1-Math.min(1,Math.max(0,jump-6)/(anime?34f:60f));
                        gate*=similarity;
                    }
                    total+=kernel[j+2]*gate;
                    weights[j/3]=gate;
                }
                float diffusionPower=power*scale;
                float redirect=adaptive&&total>0?Math.min(1.6f,original/total):1;
                for(int j=0;j<kernel.length;j+=3){
                    if(weights[j/3]==0)continue;
                    int dx=dir*kernel[j],dy=kernel[j+1];
                    float weight=kernel[j+2]*diffusionPower*weights[j/3]*redirect*(stroke?.3f:1f)/1600f;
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
