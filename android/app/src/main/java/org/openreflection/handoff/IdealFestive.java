// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Refine high-key saturated warm/cool artwork using the Ideal gold
 * route as its basis. Compact transport on locally flat red and cyan
 * material and a stronger dark-white guard preserve light cloth and glints. */
final class IdealFestive {
    private IdealFestive(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1},PASTEL_COMPACT={1,0,1,-1,1,1,0,1,2};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static int route(int[]src,int w,int left,int top,int right,int bottom,int goldRoute){
        if(goldRoute!=2&&goldRoute!=4)return 0;
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,red=0,green=0,gold=0,skin=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            }
        }
        if(n==0||100L*dark>10L*n||100L*bright<35L*n||100L*muted<20L*n
            ||100L*cyan<n||100L*red<20L*n||100L*green>=8L*n||100L*gold<20L*n||100L*skin<5L*n)return 0;
        // The existing mixed-water gold route already corrects cyan.
        // Taper the added bias when cool material is substantial.
        return goldRoute==2?21:1+Math.round(10*(1-ramp((100f*cyan/n-12)/6)));
    }
    // Select the pastel rose/blue family within the existing festive
    // calibration. The ordinary festive route remains bit-identical.
    static boolean pastel(int[]src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,red=0,gold=0,rose=0,skin=0,blush=0,cyan=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(r-g>14&&r-g<65&&g-b>-12&&g-b<25&&l>90&&l<236)blush++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*dark<=8L*n&&100L*bright>=50L*n&&100L*red>=30L*n&&100L*gold>=15L*n
            &&100L*rose>=10L*n&&100L*skin>=5L*n&&100L*blush>=10L*n&&100L*cyan>=2L*n&&100L*green<5L*n;
    }
    static float roseMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g-12)/32f)*ramp((b-g+5)/15f)*ramp((r-b+10)/20f)*ramp((y-80)/40f)*ramp((246-y)/35f);
    }
    static float blueMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-r-5)/20f)*ramp((b-r-10)/25f)*ramp((b-g+3)/20f)*ramp((y-75)/38f)*ramp((249-y)/28f);
    }
    static int pastelTarget(int t,int c,int[][] pal){
        float rose=roseMask(c),blue=blueMask(c),f=.07f*rose,f2=.035f*blue;
        int l=t>>16&255,u=t>>8&255,v=t&255;
        return Ultra.rgb(Render.clip(Math.round(l+12f*rose)),Render.clip(Math.round(u+(pal[3][1]-u)*f+(pal[4][1]-u)*f2)),
            Render.clip(Math.round(v+(pal[3][2]-v)*f+(pal[4][2]-v)*f2)));
    }
    private static float redMask(int c){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        return ramp((r-g-30)/45f)*ramp((r-b-35)/45f)*ramp((yy-45)/35f)
            *ramp((12+g-b)/25f)*ramp((240-yy)/35f);
    }
    private static float cyanMask(int c){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        return ramp((g-r-5)/20f)*ramp((b-r-8)/22f)*ramp((b-g+15)/25f)
            *ramp((yy-45)/45f)*ramp((245-yy)/30f);
    }
    static int target(int t,int c,int blueY,int blueZ,int festive){
        float cyan=cyanMask(c),f=(festive-1)*.01f*cyan;
        int u=t>>8&255,v=t&255;
        return Ultra.rgb(Render.clip(Math.round((t>>16&255)+6*cyan)),
            Render.clip(Math.round(u+(blueY-u)*f)),Render.clip(Math.round(v+(blueZ-v)*f)));
    }
    /** Warm festive artwork with substantial genuine orange/gold areas.
     * Protect the established pastel rose route; warm pigments are adjusted
     * only where the source shows both red-green and green-blue separation. */
    static boolean richGold(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,red=0,gold=0,skin=0,cyan=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*dark<=10L*n&&100L*bright>=30L*n&&100L*red>=30L*n&&100L*gold>=25L*n
            &&100L*skin>=5L*n&&100L*cyan>=2L*n&&100L*green<8L*n;
    }
    static float richGoldMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-b-17)/30f)*ramp((r-g-12)/26f)*ramp((140-(r-g))/45f)*ramp((y-80)/50f)*ramp((250-y)/32f);
    }
    static int richGoldTarget(int t,int c,int[][] palette){
        float gold=richGoldMask(c),f=.11f*gold;
        if(gold<=0)return t;
        int l=t>>16&255,u=t>>8&255,z=t&255;
        return Ultra.rgb(Render.clip(Math.round(l+3f*gold)),Render.clip(Math.round(u+(palette[2][1]-u)*f)),
            Render.clip(Math.round(z+(palette[2][2]-z)*f)));
    }
    /** Penalize dark and cool pigment together: suppressing only blue
     * would substitute conspicuous black specks in warm light midtones. */
    private static int warmChoose(int pick,float[] rgb,int[][]pal,float m){
          if(pick!=0&&pick!=4&&pick!=5)return pick;
          float best=Float.MAX_VALUE;int ink=pick;
          for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==0?7000f*m:k==4?5000f*m:k==5?5000f*.7f*m:0);if(d<best){best=d;ink=k;}}
          return ink;
    }
    /** Warm-bright scenes with a distinct cyan accent family. This gate
     * leaves the established pastel and predominantly cool routes intact. */
    static boolean acceptsFestiveCyan(int[] src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,red=0,gold=0,green=0,blue=0,brightCyan=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(g-r>20&&b-r>20&&l>125&&l<246)brightCyan++;
            if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;if(g-r>8&&g-b>12&&l>40)green++;
            if(l<100&&b-r>8&&b-g>3)blue++;
        }}
        return n>0&&100L*dark>=3L*n&&100L*dark<=12L*n&&100L*bright>=30L*n&&100L*bright<=52L*n&&100L*muted>=30L*n&&100L*muted<=60L*n&&200L*brightCyan>=7L*n&&100L*cyan>=4L*n&&100L*cyan<=14L*n&&100L*red>=22L*n&&100L*gold>=20L*n&&100L*green<5L*n&&100L*blue>=n&&100L*blue<=7L*n;
    }
    /** Blend the calibrated target toward a paper-white/blue/green mix.
     * Keep source luminance rather than replacing cyan with dark specks. */
    static int festiveCyanTarget(int t,int c,int[][] pal,float m){
        float y=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        float ratio=Math.max(0,Math.min(3,(g-r)/Math.max(1,b-r)));
        float green=Math.max(0,Math.min(.65f,(64*ratio-24)/(40+56*ratio))),blue=1-green;
        float ly=86+14*green,wh=Math.max(0,Math.min(1,(y-ly)/(224-ly)));
        // Taper toward the original target for saturated cyan so fine grain
        // does not come at the cost of stronger cyan highlights.
        float f=0.5f*m*(1-0.5f*ramp((Cartoon.spread((int)r,(int)g,(int)b)-65)/80f));int z=0;
        for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=wh*pal[1][k]+(1-wh)*(blue*pal[4][k]+green*pal[5][k]);z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));}
        return z|0xff000000;
    }
    static int protectFestiveCyan(int pick,int c,float[] rgb,int[][]pal,float m){
        int chosen=pick;float best=Float.MAX_VALUE;
        for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?65000*m:k==3?50000*m:k==0?20000*m:0);if(d<best){best=d;chosen=k;}}
        return chosen;
    }
    static float festiveCyanMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-r-14)/25f)*ramp((b-r-14)/25f)*ramp((y-100)/36f)*ramp((250-y)/25f);
    }
    /** High-key, predominantly warm illustrations with rose and gold materials,
     * some cool accents and substantial fine detail rather than large flat fills.
     * Select using the prepared source only; no image identity or crop coordinates. */
    static boolean acceptsRoseGold(int[] p,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,rose=0,red=0,gold=0,cyan=0,green=0,blue=0,texture=0;
        for(int y=step;y<h-step;y+=step){
            FrameTools.checkpoint(y);
            for(int x=step;x<w-step;x+=step){
                int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
                if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
                if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
                if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(g-r>8&&g-b>12&&l>40)green++;if(b-r>20&&b-g>12&&l>35)blue++;
                if(l>25&&l<240&&Math.max(Math.max(Cartoon.distance(c,p[i-step]),Cartoon.distance(c,p[i+step])),Math.max(Cartoon.distance(c,p[i-step*w]),Cartoon.distance(c,p[i+step*w])))>25)texture++;
            }
        }
        return n>0&&100L*dark<=8L*n&&100L*bright>=30L*n&&100L*bright<=70L*n
            &&100L*muted>=12L*n&&100L*muted<=40L*n&&100L*rose>=15L*n&&100L*rose<=40L*n
            &&100L*red>=45L*n&&100L*gold>=18L*n&&100L*cyan<=12L*n&&100L*green<=5L*n
            &&100L*blue<=18L*n&&100L*texture>=25L*n;
    }
    static byte[] roseGoldRaster(int[] pixels,Panel ideal){
        return raster(pixels,ideal,4,11,false,true,false,true);
    }
    static byte[] raster(int[] pixels,Panel ideal,int route,int festive){
        return raster(pixels,ideal,route,festive,false);
    }
    static byte[] raster(int[] pixels,Panel ideal,int route,int festive,boolean pastel){return raster(pixels,ideal,route,festive,pastel,false);}
    static byte[] raster(int[] pixels,Panel ideal,int route,int festive,boolean pastel,boolean richGold){return raster(pixels,ideal,route,festive,pastel,richGold,false);}
    static byte[] raster(int[] pixels,Panel ideal,int route,int festive,boolean pastel,boolean richGold,boolean warmViolet){
        return raster(pixels,ideal,route,festive,pastel,richGold,warmViolet,false);
    }
    private static byte[] raster(int[] pixels,Panel ideal,int route,int festive,boolean pastel,boolean richGold,boolean warmViolet,boolean roseGold){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        boolean tealScene=route==4&&IdealGold.warmTealScene(pixels,w,h),oliveScene=route==2&&!pastel&&!richGold&&!warmViolet&&IdealGold.acceptsOlivePortrait(pixels,w,h);
        boolean cyanDetailScene=!pastel&&acceptsFestiveCyan(pixels,w,h);
        byte[] raw=new byte[pixels.length/2];
        float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0],compact=pastel?PASTEL_COMPACT:COMPACT;
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0;
                int base=IdealGold.target(ideal.mapped(IdealLight.target(c)),c,route,palette[2][1],palette[2][2]);
                if(route==4)base=IdealGold.mixedTarget(base,c,palette[4][1],palette[4][2]);
                int t=target(base,c,palette[4][1],palette[4][2],festive);
                if(pastel)t=pastelTarget(t,c,palette);
                if(richGold)t=richGoldTarget(t,c,palette);
                // Local warm tone correction only on the rich-gold route.
                // The mask excludes true gold, saturated cool colors and darks.
                float warm=richGold?IdealWarmToneInk.mask(c):0;if(warm>0){
                    t=IdealWarmToneInk.target(t,c,palette,warm);
                    t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+warm)),t>>8&255,t&255);
                }
                // Local cool material/skin refinements for the warm-violet scene family.
                float metal=warmViolet?IdealGold.warmVioletMask(c):0;
                if(metal>0)t=IdealGold.warmVioletTarget(t,c,palette,metal);
                float formalSkin=warmViolet?IdealWarmToneInk.mask(c):0;
                if(formalSkin>0)t=IdealWarmToneInk.target(t,c,palette,formalSkin);
                float teal=tealScene?IdealGold.warmTealMask(c):0;
                if(teal>0)t=IdealGold.warmTealTarget(t,c,palette,teal);
                float cyanDetail=cyanDetailScene?festiveCyanMask(c):0;
                if(cyanDetail>0)t=festiveCyanTarget(t,c,palette,cyanDetail);
                float olive=oliveScene?IdealGold.olivePortraitMask(c)*0.85f:0,autumnWarm=oliveScene?IdealGold.autumnWarmMask(c)*0.2f:0,blush=oliveScene?IdealGold.autumnBlushMask(c)*0.2f:0;
                if(olive>0)t=IdealGold.olivePortraitTarget(t,c,palette,olive,5f);
                if(autumnWarm>0)t=IdealLight.rainWarmTarget(t,c,palette,autumnWarm,0);
                if(blush>0)t=IdealGold.autumnBlushTarget(t,c,palette,blush);
                float localSkin=0,neutral=0;
                if(roseGold){
                    float blue=IdealLight.rainBlueMask(c)*.4f;
                    if(blue>0)t=IdealLight.rainBlueTarget(t,c,palette,blue,.15f,8);
                    localSkin=IdealWarmToneInk.mask(c);neutral=IdealNeutralPigment.mask(c)*.6f;
                    if(neutral>0)t=IdealNeutralPigment.target(t,c,palette,neutral);
                    float lite=4*localSkin+10*ramp((yy-145)/45f)*ramp((249-yy)/20f);
                    if(lite!=0)t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+lite)),t>>8&255,t&255);
                }
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,16);
                if(warm>0)ink=warmChoose(ink,rgb,palette,warm);
                if(metal>0)ink=IdealGold.protectWarmViolet(ink,c,rgb,palette,metal);
                if(formalSkin>0)ink=IdealGold.warmVioletSkinChoose(ink,rgb,palette,formalSkin);
                // Re-apply the guard after the local pigment cost.
                if(warmViolet)ink=IdealTone.protectWhite(ink,yy,rgb,palette,16);
                if(teal>0)ink=IdealTone.protectWhite(IdealGold.protectWarmTeal(ink,c,rgb,palette,teal),yy,rgb,palette,16);
                if(cyanDetail>0)ink=IdealTone.protectWhite(protectFestiveCyan(ink,c,rgb,palette,cyanDetail),yy,rgb,palette,16);
                if(oliveScene)ink=IdealTone.protectWhite(IdealGold.protectOlive(ink,c,rgb,palette,olive,blush,65000f),yy,rgb,palette,16);
                if(roseGold){
                    if(localSkin>0)ink=IdealWarmToneInk.choose(ink,c,rgb,palette,localSkin);
                    if(neutral>0)ink=IdealNeutralPigment.choose(ink,c,rgb,palette,neutral);
                    float cool=ramp((Math.min(c>>8&255,c&255)-(c>>16&255)+9)/18f)*ramp((140-yy)/35f);
                    if(((ink==2||ink==3||ink==5)&&cool>0)||(ink==1&&yy<115)){
                        float best=Float.MAX_VALUE;int pick=ink;
                        for(int k=0;k<6;k++){
                            float d=IdealWarmToneInk.distance(rgb,palette[k])+100000f*cool*(k==2?1:k==3?.75f:k==5?.75f:0)+(k==1?85000f*ramp((115-yy)/32f):0);
                            if(d<best){best=d;pick=k;}
                        }
                        ink=IdealTone.protectWhite(pick,yy,rgb,palette,16);
                    }
                }
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float blend=.4f*Math.max(redMask(c),cyanMask(c));
                if(pastel)blend=Math.max(blend,.45f*Math.max(roseMask(c),blueMask(c)));
                // Retain compact fine-grained transport on gradual warm fills.
                blend=Math.max(blend,.75f*warm);
                blend=Math.max(blend,0.85f*metal);blend=Math.max(blend,.65f*formalSkin);
                blend=Math.max(blend,0.3f*teal);blend=Math.max(blend,0.4f*cyanDetail);
                blend=Math.max(blend,0.85f*Math.max(olive,blush));if(roseGold)blend=Math.max(blend,.7f)*ramp((90-Math.max(g1,g2))/85f);else blend*=ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-blend);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
                if(blend>0)for(int j=0;j<compact.length;j+=3){
                    int dx=dir*compact[j],dy=compact[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=compact[j+2]/4f*blend;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
}
