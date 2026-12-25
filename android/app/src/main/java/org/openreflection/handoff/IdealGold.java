// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Independent golden-hue compensation for bright, predominantly warm
 * artwork. The calibrated yellow pigment supplies the opponent target;
 * bounded interpolation cannot overshoot it. Pure white, dark materials
 * and green-dominant palettes are not changed. */
final class IdealGold {
    private IdealGold(){}
    static final int WARM_MIDTONE=7;
    private static float ramp(float x){
        float t=Math.max(0,Math.min(1,x));
        return t*t*(3-2*t);
    }
    static int route(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,gold=0,bright=0,green=0,dark=0,skin=0,blue=0,cyan=0,water=0,muted=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(l<65)dark++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(g-r>8&&b-r>10&&b>=g-4&&l>55&&l<185)water++;
            }
        }
        // Gold-rich mixed midtone lighting: distinguish from vivid nearly
        // monochromatic autumn scenes and the existing bright gold routes.
        if(n>0&&100L*gold>=38L*n&&100L*bright>=4L*n&&100L*bright<25L*n
            &&100L*green<5L*n&&100L*dark<28L*n&&100L*muted>=12L*n&&100L*muted<48L*n
            &&100L*(blue+cyan)<12L*n)return WARM_MIDTONE;
        if(n==0||100L*gold<15L*n||100L*bright<25L*n||100L*green>=10L*n||100L*dark>=20L*n)return 0;
        if(100L*gold>=45L*n&&100L*skin<35L*n&&100L*(blue+cyan)<12L*n)return 6;
        // Leave saturated palettes (for example vivid desert/tropical art)
        // on the existing gold path: the cool-material and sage correction
        // is intended for mixed artwork with a substantial muted component.
        return 100L*water>=4L*n&&100L*muted>=20L*n?4:2;
    }
    static int target(int mapped,int c,int route,int yellowY,int yellowZ){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float gold=ramp((g-b-12)/35f)*ramp((r-g-2)/14f)*ramp((80-(r-g))/35f)*ramp((y-105)/45f)*ramp((254-y)/25f);
        if(gold==0||route==WARM_MIDTONE)return mapped;
        float mix=route==6?3*.08f:2*.08f,f=gold*mix,lift=route==6?8:0;
        int l=mapped>>16&255,u=mapped>>8&255,v=mapped&255;
        return Ultra.rgb(Render.clip(Math.round(l+lift*gold)),Render.clip(Math.round(u+(yellowY-u)*f)),Render.clip(Math.round(v+(yellowZ-v)*f)));
    }
    // The cool material in a mixed warm/cool composition is frequently
    // darker and greener than its source. Move its opponent coordinates
    // partway toward the calibrated blue ink, and lift only muted
    // sage midtones without changing their hue. Retain the gold target.
    static int mixedTarget(int t,int c,int blueY,int blueZ){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float water=ramp((g-r-5)/18f)*ramp((b-r-6)/18f)*ramp((b-g+8)/12f)
            *ramp((y-35)/30f)*ramp((220-y)/35f);
        float sage=ramp((12-Math.abs(r-g))/12f)*ramp((g-b-7)/15f)
            *ramp((y-70)/35f)*ramp((220-y)/40f);
        float f=.18f*water;
        int l=t>>16&255,u=t>>8&255,v=t&255;
        if(water>0)t=Ultra.rgb(Render.clip(Math.round(l+12*water)),Render.clip(Math.round(u+(blueY-u)*f)),Render.clip(Math.round(v+(blueZ-v)*f)));
        if(sage>0)t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+8*sage)),t>>8&255,t&255);
        return t;
    }
    /** Bright mixed warm artwork with meaningful blue/violet detail. Keep
     * heavily saturated, predominantly cool and dark scenes on their own routes. */
    static boolean acceptsWarmViolet(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,gold=0,skin=0,red=0,blue=0,cyan=0,green=0,violet=0,muted=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
                if(l<65)dark++;if(l>185)bright++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(Cartoon.spread(r,g,b)<38)muted++;
            }
        }
        return n>0&&100L*dark>=4L*n&&100L*dark<=18L*n&&100L*bright>=30L*n&&100L*bright<=65L*n
            &&100L*gold>=20L*n&&100L*gold<=50L*n&&100L*red>=15L*n&&100L*red<=40L*n&&100L*skin>=8L*n
            &&200L*(blue+violet)>=9L*n&&100L*violet>=2L*n&&100L*cyan<=12L*n&&100L*green<8L*n&&100L*muted>=25L*n;
    }
    static float warmVioletMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-4)/20f)*ramp((b-g-5)/20f)*ramp((y-35)/30f)*ramp((205-y)/40f)*ramp((30-(g-r))/20f);
    }
    /** Constrained black/red/blue mixture with a soft white shoulder,
     * expressed in the existing Ideal spectral coordinates. The local mask
     * feathers the correction rather than shifting genuine gold or skin. */
    static int warmVioletTarget(int t,int c,int[][]pal,float m){
        float r=(c>>16&255)-48,g=(c>>8&255)-48,b=(c&255)-48;int y=Quality.luma(c);
        float red=Math.max(0,.00802661f*r-.00021515f*g-.00149775f*b);
        float blue=Math.max(0,-.00191977f*r+.00494836f*g+.01040977f*b);
        float norm=Math.max(1,red+blue);red/=norm;blue/=norm;float black=1-red-blue;
        float white=Math.max(0,Math.min(.45f,(y-85)/155f)),f=0.85f*m;
        int mapped=0;
        for(int k=0;k<3;k++){
            float p=(1-white)*(pal[0][k]*black+pal[3][k]*red+pal[4][k]*blue)+white*pal[1][k];
            int z=t>>(16-8*k)&255;mapped=(mapped<<8)|Render.clip(Math.round(z+(p-z)*f));
        }
        return mapped|0xff000000;
    }
    // Yellow and green are particularly conspicuous in cool metal shading.
    static int protectWarmViolet(int ink,int c,float[]rgb,int[][]pal,float m){
        if(m<=0||ink==0||ink==1||ink==3||ink==4)return ink;
        float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){
            float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?15000f*m:k==5?15000f*.65f*m:0);
            if(d<best){best=d;p=k;}
        }
        return p;
    }
    // Balance the costs together to avoid substituting black for cool dots.
    static int warmVioletSkinChoose(int ink,float[]rgb,int[][]pal,float m){
        if(m<=0||(ink!=0&&ink!=4&&ink!=5))return ink;
        float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){
            float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==0?6500f*m:k==4?6000f*m:k==5?8000f*m:0);
            if(d<best){best=d;p=k;}
        }
        return p;
    }
    /** Bright warm artwork with meaningful cyan content. Select by palette
     * statistics only; the per-pixel mask below excludes true warm pigments,
     * green foliage, near-black outlines and bright white highlights. */
    static boolean warmTealScene(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,gold=0,skin=0,red=0,green=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>7&&g-b>17&&l>100)gold++;
            if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
        }}
        return n>0&&100L*dark<12L*n&&100L*bright>=35L*n&&100L*bright<=75L*n
            &&100L*muted>=40L*n&&100L*cyan>=4L*n&&100L*cyan<18L*n&&100L*gold>=15L*n
            &&100L*skin>=8L*n&&100L*red>=15L*n&&100L*red<45L*n&&100L*green<9L*n;
    }
    static float warmTealMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-r-5)/20f)*ramp((b-r-5)/20f)*ramp((b-g+17)/22f)*
            ramp((g-b+25)/35f)*ramp((y-40)/30f)*ramp((205-y)/45f);
    }
    static int warmTealTarget(int t,int c,int[][]pal,float m){
        // The blue/green paper opponent axis needs only the white OR
        // black luminance shoulder, avoiding unnecessary contrasting dots.
        float g=c>>8&255,b=c&255,y=Quality.luma(c);
        float blue=Math.max(0,Math.min(1,(b-g+40)/80f)),green=1-blue;
        float inkL=100f*green+86f*blue;
        float wh=Math.max(0,Math.min(1,(y-inkL)/134f));
        float bk=Math.max(0,Math.min(1,(inkL-y)/45f));
        float gr=green*(1-wh-bk),bl=blue*(1-wh-bk);
        float f=m;int z=0;
        for(int k=0;k<3;k++){
            float u=t>>(16-8*k)&255,p=bk*pal[0][k]+gr*pal[5][k]+bl*pal[4][k]+wh*pal[1][k];
            z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));
        }return z|0xff000000;
    }
    // Penalize black above the genuine shadow floor and restrict warm
    // particles within cool midtones. The callers retain the white guard.
    static int protectWarmTeal(int ink,int c,float[]rgb,int[][]pal,float m){
        if(m<=0||ink==4||ink==5)return ink;
        int y=Quality.luma(c);float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){
            float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?140000f*m:k==3?140000f*1.4f*m:
                k==0?55000f*m*ramp((y-62)/30f):k==1?25000f*m*ramp((145-y)/45f):0);
            if(d<best){best=d;p=k;}
        }return p;
    }
    /** Mixed gold and blue/violet artwork with substantial bright and
     * muted areas. Preserve established palettes outside this family. */
    static boolean acceptsPainterlyCool(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,blue=0,cyan=0,skin=0,gold=0,red=0,green=0,violet=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
            if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
        }}
        return n>0&&100L*dark>=8L*n&&100L*dark<=22L*n&&100L*bright>=24L*n&&100L*bright<=62L*n
           &&100L*muted>=26L*n&&100L*muted<=68L*n&&100L*blue>=16L*n&&100L*cyan>=3L*n&&100L*cyan<=20L*n
           &&100L*skin>=3L*n&&100L*gold>=13L*n&&100L*gold<=40L*n&&100L*red>=6L*n&&100L*red<=30L*n&&100L*green<5L*n&&100L*violet>=5L*n;
    }
    /** Feather the blue/violet midtone correction above the shadow floor. */
    static float painterlyCoolMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-2)/22f)*ramp((b-g-3)/22f)*ramp((y-65)/35f)*ramp((249-y)/35f)*ramp((32-g+r)/22f);
    }
    static int painterlyTarget(int t,int c,int[][]pal,float m){return IdealLight.coolLanternTarget(t,c,pal,m);}
    static int protectPainterly(int ink,int c,float[]rgb,int[][]pal,float m){
        if(m<=0)return ink;int y=Quality.luma(c);float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?25000*m:k==5?25000*.75f*m:k==1?25000*.3f*m*ramp((115-y)/40f):0);if(d<best){best=d;p=k;}}
        return p;
    }
    /** Warm mixed-light scenes with a measurable olive component.
     * The local target uses the actual yellow-green pigment axis,
     * moderating black only above the genuine shadow floor. */
    static boolean acceptsOlivePortrait(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,gold=0,red=0,green=0,blue=0,cyan=0,skin=0,olive=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            if(g-b>35&&r-g>=-10&&r-g<30&&g-b-(r-g)>19&&l>55&&l<210)olive++;
        }}
        return n>0&&100L*dark<20L*n&&100L*bright>=25L*n&&100L*bright<=75L*n&&100L*muted>=20L*n&&100L*muted<=80L*n
           &&100L*gold>=10L*n&&100L*gold<=45L*n&&100L*red>=10L*n&&100L*red<=55L*n&&100L*green<12L*n&&100L*blue<12L*n&&100L*cyan<12L*n&&100L*skin>=5L*n&&100L*skin<=40L*n&&200L*olive>=3L*n;
    }
    static float olivePortraitMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-b-28)/24f)*ramp((32-r+g)/22f)*ramp((r-g+15)/15f)*ramp((g-b-r+g-12)/25f)*ramp((y-45)/25f)*ramp((185-y)/45f);
    }
    static int olivePortraitTarget(int t,int c,int[][]pal,float m,float lift){
        float r=c>>16&255,g=c>>8&255,y=Quality.luma(c)+lift*m;
        float yellow=Math.max(.05f,Math.min(.95f,(r-g+36f)/80f)),green=1-yellow,ly=100+91*yellow;
        float white=Math.max(0,Math.min(1,(y-ly)/(224-ly))),black=Math.max(0,Math.min(1,(ly-y)/(ly-48)));int z=0;
        for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=white*pal[1][k]+black*pal[0][k]+(1-white-black)*(yellow*pal[2][k]+green*pal[5][k]);z=(z<<8)|Render.clip(Math.round(u+(p-u)*m));}return z|0xff000000;
    }
    static float autumnWarmMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g-13)/25f)*ramp((g-b-4)/18f)*ramp((y-55)/35f)*ramp((190-y)/40f)*ramp((35-g+b)/20f);
    }
    static float autumnBlushMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g-4)/14f)*ramp((b-g+11)/17f)*ramp((y-165)/35f)*ramp((245-y)/25f)*ramp((50-r+g)/20f);
    }
    static int autumnBlushTarget(int t,int c,int[][]pal,float m){
        float y=Quality.luma(c),white=Math.max(0,Math.min(1,(y-88)/136f));int z=0;
        for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=white*pal[1][k]+(1-white)*pal[3][k];z=(z<<8)|Render.clip(Math.round(u+(p-u)*m));}return z|0xff000000;
    }
    static int protectOlive(int ink,int c,float[]rgb,int[][]pal,float m,float blush,float pen){
        if(m<=0&&blush<=0)return ink;int y=Quality.luma(c);float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==3?pen*m:k==4?pen*m+.6f*pen*blush:k==5?.7f*pen*blush:k==2?.5f*pen*blush:k==0?1.4f*pen*m*ramp((y-72)/50f)+.6f*pen*blush:k==1?.5f*pen*m*ramp((155-y)/40f):0);if(d<best){best=d;p=k;}}return p;
    }
    static float midWarmMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-b-7)/30f)*ramp((r-g-1)/13f)*ramp((y-60)/42f)*ramp((250-y)/25f);
    }
    // Warm gold needs a stronger yellow-opponent correction than rose or
    // skin. Keep luminance and other pigments on their independent axes.
    static int midWarmTarget(int t,int c,int yellowY,int yellowZ,float heat){
        int r=c>>16&255,g=c>>8&255,b=c&255;
        float f=heat*(.15f+.24f*ramp((g-b-.65f*(r-g)-8)/35f));
        if(f<=0)return t;
        return Ultra.rgb(t>>16&255,Render.clip(Math.round((t>>8&255)+(yellowY-(t>>8&255))*f)),
            Render.clip(Math.round((t&255)+(yellowZ-(t&255))*f)));
    }
    static int protectMidWarm(int ink,float[]rgb,int[][]pal,float heat){
        if(heat<=0||(ink!=4&&ink!=5))return ink;
        float best=Float.MAX_VALUE;int out=ink;
        for(int k=0;k<6;k++){
            float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==4||k==5?8000f*heat:0);
            if(d<best){best=d;out=k;}
        }
        return out;
    }
    /** Gold, jade and blue materials in bright mixed artwork. Source-only
     * statistics keep this independent from the camera-calibrated profiles. */
    static boolean acceptsGoldenJade(int[] src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,gold=0,green=0,blue=0,cyan=0,red=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(r-g>7&&g-b>17&&l>100)gold++;
            if(g-r>8&&g-b>12&&l>40)green++;
            if(b-r>20&&b-g>12&&l>35)blue++;
            if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>32&&r-b>35&&l>48)red++;
        }}
        return n>0&&100L*dark<20L*n&&100L*bright>=25L*n&&100L*bright<=70L*n
            &&100L*muted<35L*n&&100L*gold>=35L*n&&100L*green>=8L*n&&100L*green<=35L*n
            &&100L*(blue+cyan)>=10L*n&&100L*red>=12L*n&&100L*red<=55L*n;
    }
    static byte[] rasterGoldenJade(int[] pixels,Panel ideal){
        return raster(pixels,ideal,true,WARM_MIDTONE,true);
    }
    /** Mixed warm rose, gold, skin and darker neutral materials.
     * Keep heavily blue, green, dark or high-key art on its existing paths. */
    static boolean acceptsFestivalRoseGold(int[] src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,gold=0,red=0,rose=0,skin=0,green=0,blue=0,cyan=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(r-g>7&&g-b>17&&l>100)gold++;
            if(r-g>32&&r-b>35&&l>48)red++;
            if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
            if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            if(g-r>8&&g-b>12&&l>40)green++;
            if(b-r>20&&b-g>12&&l>35)blue++;
            if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
        }}
        return n>0&&100L*dark>=3L*n&&100L*dark<=20L*n&&100L*bright>=25L*n&&100L*bright<=50L*n
            &&100L*muted>=20L*n&&100L*muted<=65L*n&&100L*gold>=10L*n&&100L*gold<=30L*n
            &&100L*red>=25L*n&&100L*red<=65L*n&&100L*rose>=15L*n&&100L*skin>=6L*n
            &&100L*green<8L*n&&100L*cyan<12L*n&&100L*blue<12L*n;
    }
    /** Scarlet-dominant warm material with a smaller rose component.
     * Reuse the independent gold/rose transport, retaining previous families. */
    static boolean acceptsScarletGold(int[] src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,gold=0,red=0,rose=0,skin=0,green=0,blue=0,cyan=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(r-g>7&&g-b>17&&l>100)gold++;
            if(r-g>32&&r-b>35&&l>48)red++;
            if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
            if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            if(g-r>8&&g-b>12&&l>40)green++;
            if(b-r>20&&b-g>12&&l>35)blue++;
            if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
        }}
        return n>0&&100L*dark>=3L*n&&100L*dark<=20L*n&&100L*bright>=25L*n&&100L*bright<=50L*n
            &&100L*muted>=20L*n&&100L*muted<=65L*n&&100L*gold>=15L*n&&100L*gold<=30L*n
            &&100L*red>=35L*n&&100L*red<=65L*n&&100L*rose>=8L*n&&100L*rose<15L*n&&100L*skin>=6L*n
            &&100L*green<8L*n&&100L*cyan<12L*n&&100L*blue<12L*n;
    }
    static byte[] rasterFestivalRoseGold(int[] pixels,Panel ideal){
        return raster(pixels,ideal,true,0,false);
    }
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route){
        int w=FrameTools.width(pixels);
        return raster(pixels,ideal,light,route,route==4&&acceptsGoldenJade(pixels,w,pixels.length/w));
    }
    private static byte[] raster(int[] pixels,Panel ideal,boolean light,int route,boolean goldenJade){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        boolean midWarm=route==WARM_MIDTONE||goldenJade; boolean scarlet=(route==2||route==4)&&acceptsScarletGold(pixels,w,h); boolean festivalRose=route==0||(route==2&&acceptsFestivalRoseGold(pixels,w,h))||scarlet;
        boolean painter=route==4&&acceptsPainterlyCool(pixels,w,h),oliveScene=route==2&&acceptsOlivePortrait(pixels,w,h);
        byte[] raw=new byte[pixels.length/2];
        float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int yellowY=palette[2][1],yellowZ=palette[2][2],blueY=palette[4][1],blueZ=palette[4][2];
        int[] fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],t=target(ideal.mapped(light||midWarm?IdealLight.target(c):c),c,route,yellowY,yellowZ),key=0;
                if(route==0)t=ideal.mapped(IdealLight.target(c));
                if(route==4)t=mixedTarget(t,c,blueY,blueZ);
                float cool=painter?painterlyCoolMask(c)*0.7f:0;
                if(cool>0)t=painterlyTarget(t,c,palette,cool);
                float olive=oliveScene?olivePortraitMask(c)*0.85f:0,autumnWarm=oliveScene?autumnWarmMask(c)*0.2f:0,blush=oliveScene?autumnBlushMask(c)*0.2f:0;
                if(olive>0)t=olivePortraitTarget(t,c,palette,olive,5f);
                if(autumnWarm>0)t=IdealLight.rainWarmTarget(t,c,palette,autumnWarm,0);
                if(blush>0)t=autumnBlushTarget(t,c,palette,blush);
                float heat=midWarm?midWarmMask(c)*(goldenJade?(route==4?.35f:.75f):1f):0;
                if(heat>0)t=midWarmTarget(t,c,yellowY,yellowZ,heat);
                int rr=c>>16&255,gg=c>>8&255,bb=c&255,yy=Quality.luma(c);
                float jade=goldenJade?.35f*ramp((gg-rr-5)/22f)*ramp((gg-bb+8)/32f)*ramp((bb-rr+18)/28f)*ramp((yy-45)/30f)*ramp((222-yy)/35f):0;
                float navy=goldenJade?.35f*ramp((bb-rr-8)/30f)*ramp((bb-gg-4)/24f)*ramp((yy-12)/24f)*ramp((225-yy)/40f):0;
                float sage=goldenJade?.35f*olivePortraitMask(c):0;
                if(jade>0)t=warmTealTarget(t,c,palette,jade);
                if(navy>0)t=IdealLight.duskBlueTarget(t,c,palette,navy,8f);
                if(sage>0)t=olivePortraitTarget(t,c,palette,sage,5f);
                float turquoise=midWarm?warmTealMask(c)*.45f:0;
                if(turquoise>0)t=warmTealTarget(t,c,palette,turquoise);
                float rubyM=festivalRose?(scarlet?0.5f:.35f)*IdealBrightMixed.rubyScarletMask(c):0, rubyB=festivalRose?(scarlet?0.35f:.35f)*IdealBrightMixed.rubyBlushMask(c):0;
                float goldM=festivalRose?(scarlet?0.65f:.35f)*midWarmMask(c):0, neutralM=festivalRose?(scarlet?0.35f:.35f)*IdealNeutralPigment.mask(c):0, skinM=festivalRose?(scarlet?0.55f:.35f)*IdealWarmToneInk.mask(c):0;
                float shadowM=festivalRose?.35f*ramp((bb-rr+8)/20f)*ramp((gg-rr+8)/20f)*ramp((138-yy)/50f):0;
                float roseM=festivalRose&&route!=0?(scarlet?0.4f:.35f)*ramp((rr-gg-14)/35f)*ramp((bb-gg-1)/25f)*ramp((yy-50)/35f)*ramp((220-yy)/35f):0;
                if(rubyM>0||rubyB>0)t=IdealBrightMixed.rubyTarget(t,c,palette,rubyM*(1-midWarmMask(c)),rubyB);
                if(goldM>0)t=midWarmTarget(t,c,yellowY,yellowZ,goldM);
                if(neutralM>0)t=IdealNeutralPigment.target(t,c,palette,neutralM);
                if(skinM>0)t=IdealWarmToneInk.target(t,c,palette,skinM);
                if(roseM>0)t=IdealBrightMixed.formalRoseTarget(t,c,palette,roseM);
                float darkMat=festivalRose&&route!=0?Math.max(ramp((44-Cartoon.spread(rr,gg,bb))/30f),IdealShadow.coolNightMask(c))*ramp((142-yy)/50f)*ramp((yy-18)/25f)*ramp((25-gg+bb)/18f):0;
                if(darkMat>0)t=IdealShadow.neutralStoneTarget(t,c,palette,darkMat*(scarlet?0.65f:.65f));
                if(darkMat>0){
                    float bl=ramp((bb-rr+5)/24f),red=ramp((rr-gg+8)/24f)*.32f;float amt=Math.max(0f,Math.min(1f,(yy-45)/43f)),white=ramp((yy-92)/103f)*.45f;
                    float pigment=amt*(1-white),bFrac=bl*(1-red),rFrac=red;
                    float blend=(scarlet?0.55f:.5f)*darkMat*ramp((bb-gg+8)/23f);int zz=0;
                    for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,desired=white*palette[1][k]+pigment*(bFrac*palette[4][k]+rFrac*palette[3][k]+(1-bFrac-rFrac)*palette[0][k])+(1-white-pigment)*palette[0][k];zz=(zz<<8)|Render.clip(Math.round(u+(desired-u)*blend));}t=zz|0xff000000;
                }
                float coolArmor=scarlet?IdealBrightMixed.paintedBlueMask(c)*0.45f:0;
                if(coolArmor>0)t=IdealBrightMixed.paintedBlueTarget(t,c,palette,coolArmor);
                float roseMat=festivalRose&&route!=0?ramp((rr-gg-15)/35f)*ramp((bb-gg+4)/20f)*ramp((yy-55)/30f)*ramp((225-yy)/45f):0;

                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=ideal.choose(key);
                if(route==4)ink=IdealTone.protectWhite(ink,Quality.luma(c),rgb,palette,4);
                if(painter)ink=IdealTone.protectWhite(protectPainterly(ink,c,rgb,palette,cool),Quality.luma(c),rgb,palette,16);
                if(oliveScene)ink=IdealTone.protectWhite(protectOlive(ink,c,rgb,palette,olive,blush,65000f),Quality.luma(c),rgb,palette,16);
                if(midWarm){
                    ink=protectMidWarm(ink,rgb,palette,heat);
                    if(turquoise>0)ink=protectWarmTeal(ink,c,rgb,palette,turquoise);
                    if(jade>0)ink=protectWarmTeal(ink,c,rgb,palette,jade);
                    if(navy>0)ink=IdealLight.protectBlueDusk(ink,c,rgb,palette,navy,0);
                    if(route!=4&&navy>0&&(ink==2||ink==5||ink==3)){
                        float m=navy/.35f;
                        float best=Float.MAX_VALUE;int chosen=ink;
                        for(int k=0;k<6;k++){if(k==1&&yy<88)continue;float dis=IdealWarmToneInk.distance(rgb,palette[k])+(k==2?15000f*m:k==3||k==5?9000f*m:0);if(dis<best){best=dis;chosen=k;}}
                        ink=chosen;
                    }

                    ink=IdealTone.protectWhite(ink,Quality.luma(c),rgb,palette,16);
                }
                if(festivalRose){
                    if(neutralM>0)ink=IdealNeutralPigment.choose(ink,c,rgb,palette,neutralM);
                    if(skinM>0)ink=IdealWarmToneInk.choose(ink,c,rgb,palette,skinM);
                    if(shadowM>0&&(ink==2||ink==3||ink==5)){float best=Float.MAX_VALUE; int pick=ink;for(int k=0;k<6;k++){if(k==1&&yy<88)continue;float cost=IdealWarmToneInk.distance(rgb,palette[k])+(k==2?25000*shadowM:k==3||k==5?15000*shadowM:0);if(cost<best){best=cost;pick=k;}}ink=pick;}
                    ink=IdealTone.protectWhite(ink,yy,rgb,palette,16);
                    if((darkMat>0||roseMat>0)&&(ink==2||ink==5||ink==3&&darkMat>0||ink==1&&darkMat>0)){
                        float best=Float.MAX_VALUE;int pick=ink;
                        for(int k=0;k<6;k++){if(k==1&&yy<=68)continue;float cost=IdealWarmToneInk.distance(rgb,palette[k])+(k==2?(scarlet?170000f:55000f)*darkMat+25000f*roseMat:k==5?(scarlet?76500.0f:27500f)*darkMat+16250f*roseMat:k==3?16500f*darkMat*ramp((gg-rr+12)/18f):k==1?50000f*darkMat*ramp((135-yy)/55f):0);if(cost<best){best=cost;pick=k;}}
                        ink=pick;
                    }
                }
                if(scarlet&&coolArmor>0)ink=IdealTone.protectWhite(IdealBrightMixed.protectPaintedBlue(ink,c,rgb,palette,coolArmor,0),yy,rgb,palette,16);
                float coat=scarlet?IdealLight.darkDuskCoatMask(c)*0.45f:0;
                if(coat>0)ink=IdealTone.protectWhite(IdealLight.protectDarkDuskCoat(ink,c,rgb,palette,coat),yy,rgb,palette,16);
                if(!painter&&!oliveScene&&!midWarm&&!festivalRose)pixels[i]=Photo.palette[ink];
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;if(painter||oliveScene||midWarm||festivalRose){if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);}
                float f=Math.max((0.8f)*cool,Math.max(0.85f*Math.max(olive,blush),(goldenJade?Math.max(Math.min(1,heat),Math.max(jade,Math.max(navy,sage))):0.85f*heat)))*ramp((35-Math.max(g1,g2))/30f);
                if(festivalRose){
                    float mat=Math.max(Math.max(ramp((rr-gg-5)/30f)*ramp((225-yy)/40f),ramp((38-Cartoon.spread(rr,gg,bb))/30f)*ramp((yy-45)/35f)),ramp((140-yy)/80f));
                    f=Math.max(f,(route==0?.85f:scarlet?0.7f:.65f)*mat*ramp((35-Math.max(g1,g2))/30f));
                }
                if(scarlet)f=Math.max(f,Math.max(0.85f*darkMat,0.6f*coat)*ramp((35-Math.max(g1,g2))/30f));
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-f);float[] dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(scarlet?1-(k==0?0.04f:0.12f)*darkMat-(k==0?0:0.08f*coat):1);
                }
                if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(scarlet?1-(k==0?0.04f:0.12f)*darkMat-(k==0?0:0.08f*coat):1);}
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        if(painter||oliveScene||midWarm||festivalRose)for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
}
