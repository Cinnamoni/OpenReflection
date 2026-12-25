// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Local regulation of the Ideal LUT's spectral error transport. A bounded
 * low-light DC compensation offsets reduced residual transport, retaining
 * source contrast while reducing conspicuous high-energy quantization
 * excursions. No pigment is prohibited and no camera RGB mixture is used. */
final class IdealShadow {
    private IdealShadow(){}
    private static final int[] SATIN_COMPACT={1,0,2,-1,1,1,0,1,1};
    private static final float[] MASK=new float[256], D1=new float[256], D2=new float[256], DIM=new float[256];
    static {
        for(int y=0;y<256;y++){
            MASK[y]=ramp((95-y)/50f);
            DIM[y]=ramp((75-y)/30f);
            D1[y]=ramp((y-8)/22f);
            D2[y]=ramp((100-y)/35f);
        }
    }
    private static float ramp(float x){
        float t=Math.max(0,Math.min(1,x));
        return t*t*(3-2*t);
    }
    // Apply only when shadow structure is a substantial component of the
    // visible source. Preserve strongly saturated blue and extremely muted
    // deep scenes, where the compensation can change their hue or detail.
    static int route(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),count=0,dark=0,deep=0,muted=0,blue=0,coolDark=0,bright=0,cool=0,warmDark=0,neutral=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                count++;
                if(l<65)dark++;
                if(l<35)deep++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<12)neutral++;
                if(l>35&&((g-r>12&&b-r>12&&Math.abs(b-g)<55)||(b-r>20&&b-g>12)))cool++;
                if(l<105&&r-b>9&&g-b>3)warmDark++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(l<100&&b-r>8&&b-g>3)coolDark++;
            }
        }
        // Stage lighting: a largely neutral, dark negative space with
        // a small illuminated subject can tolerate a separate spectral
        // compensation. Preserve deep saturated night scenes and mist.
        if(count>0&&100L*dark>=70L*count&&100L*deep>=50L*count
            &&100L*muted>=65L*count&&100L*neutral>=40L*count
            &&200L*bright>=3L*count&&(100L*warmDark>=8L*count||100L*neutral>=60L*count)
            &&100L*coolDark<=60L*count)return 3;
        // High-key pastel fields with substantial dark material can have
        // visible white specks despite accurate average colour. Select
        // large flat, softly coloured surfaces, not grayscale or deep
        // saturated scenes; retain the existing base Light shoulder.
        if(count>0&&100L*bright>=50L*count&&100L*dark>=10L*count&&100L*dark<=35L*count
            &&100L*deep<=20L*count&&100L*muted>=75L*count
            &&100L*neutral<75L*count&&100L*coolDark<=20L*count){
            int flat=0;
            for(int y=top+step;y<bottom-step;y+=step){
                FrameTools.checkpoint(y-top);
                for(int x=left+step;x<right-step;x+=step){
                    int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                    if(l<=45||l>=240)continue;
                    int gap=0;
                    for(int j=0;j<4;j++){
                        int q=src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];
                        gap=Math.max(gap,Math.max(Math.abs(r-(q>>16&255)),Math.max(Math.abs(g-(q>>8&255)),Math.abs(b-(q&255)))));
                    }
                    if(gap<10)flat++;
                }
            }
            if(100L*flat>=40L*count)return 4;
        }
        // In mixed-light, high-key art, bright cool pigments can occupy
        // enough of the crop to hide a smaller but important warm shadow
        // region. Recover that region without weakening the deep-scene guard.
        boolean mixedLight=100L*bright>=25L*count&&100L*cool>=15L*count
            &&100L*warmDark>=5L*count&&2L*deep<=dark;
        if(count==0||100L*dark<(mixedLight?15L:20L)*count||100L*deep>55L*count
            ||(100L*muted>75L*count&&100L*coolDark<60L*count)
            ||((100L*blue>65L*count||100L*coolDark>60L*count)&&100L*muted<30L*count))
            return 0;
        // Dark cool gradients need additional luminance compensation and
        // modest opponent-axis regulation to retain the underlying detail.
        return 100L*coolDark>=45L*count?2:1;
    }
    /** Dense warm-toned structures and materials at dusk. They retain
     * fine linework better with the existing mixed-contrast transport:
     * less shadow lift, damped luminance feedback and protected paper
     * white. This uses the visible prepared palette and local texture,
     * not the identity, position or subject of an illustration. */
    static boolean acceptsWarmBuiltMaterial(int[] pixels,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,red=0,gold=0,warm=0,green=0,blue=0,cyan=0;
        for(int y=step;y<h-step;y+=step){
            FrameTools.checkpoint(y);
            for(int x=step;x<w-step;x+=step){
                int c=pixels[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
                if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(l<105&&r-b>9&&g-b>3)warm++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            }
        }
        if(n==0||100L*dark<15L*n||100L*dark>55L*n||100L*deep>36L*n||100L*bright>15L*n
            ||100L*red<30L*n||100L*gold<8L*n||100L*warm<15L*n||100L*warm>65L*n
            ||100L*green>=5L*n||100L*blue>=12L*n||100L*cyan>=15L*n)return false;
        int flat=0,texture=0;
        for(int y=step;y<h-step;y+=step){
            FrameTools.checkpoint(y);
            for(int x=step;x<w-step;x+=step){
                int i=y*w+x,c=pixels[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),gap=0;
                for(int j=0;j<4;j++){
                    int q=pixels[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];
                    gap=Math.max(gap,Math.max(Math.abs(r-(q>>16&255)),Math.max(Math.abs(g-(q>>8&255)),Math.abs(b-(q&255)))));
                }
                if(gap<10&&l>45&&l<240)flat++;
                if(gap>25&&l>25&&l<240)texture++;
            }
        }
        return 100L*texture>=40L*n&&100L*flat<=35L*n;
    }
    /** Mixed warm and cool illumination with shallow, colored shadows.
     * Use stronger luminance residual damping and less lift to avoid
     * isolated white ink while preserving bright windows and edge detail. */
    static boolean mixedContrast(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,cyan=0,blue=0,red=0,gold=0,green=0,skin=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l<35)deep++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            }
        }
        return n>0&&100L*dark>=15L*n&&100L*dark<=35L*n&&100L*deep<8L*n
            &&100L*bright>=20L*n&&100L*bright<=40L*n&&100L*muted>=25L*n&&100L*muted<=52L*n
            &&100L*cyan>=15L*n&&100L*cyan<=40L*n&&100L*blue>=18L*n&&100L*blue<=55L*n
            &&100L*red>=8L*n&&100L*red<=26L*n&&100L*gold>=3L*n&&100L*gold<=15L*n
            &&100L*green<8L*n&&100L*skin<15L*n;
    }
    /** A sizeable, moderately dark muted region can suffer isolated
     * paper-white excursions without being a truly low-key scene.
     * Preserve vivid, gold and very deep palettes on their existing path. */
    static boolean acceptsWhiteGuard(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,skin=0,gold=0,rose=0,green=0,red=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l<35)deep++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>32&&r-b>35&&l>48)red++;
            }
        }
        return n>0&&100L*dark>=25L*n&&100L*dark<=70L*n&&100L*deep>=2L*n&&100L*deep<=35L*n
            &&100L*bright>=2L*n&&100L*bright<=35L*n&&100L*muted>=72L*n
            &&100L*skin<=30L*n&&100L*gold<=12L*n&&100L*rose<=20L*n&&100L*green<10L*n&&100L*red<18L*n;
    }
    private static float distance(float[] v,int[] pigment){
        float d=0;for(int k=0;k<3;k++){float e=v[k]-pigment[k];d+=e*e;}return d;
    }
    static int protectStrayInk(int ink,int c,float[] rgb,int[][] palette){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        ink=IdealTone.protectWhite(ink,y,rgb,palette,16);
        if(ink==1&&y<112){
            float best=distance(rgb,palette[1])+22000*ramp((112-y)/32f);
            for(int n=0;n<6;n++)if(n!=1){float d=distance(rgb,palette[n]);if(d<best){best=d;ink=n;}}
        }
        if(ink==2&&y<120){
            float m=Math.max(ramp((20-Cartoon.spread(r,g,b))/18f),ramp((g-r+8)/17f)*ramp((b-r+10)/18f))*ramp((125-y)/45f);
            if(m>0){
                float best=distance(rgb,palette[2])+26000*m;
                for(int n=0;n<6;n++)if(n!=1&&n!=2){float d=distance(rgb,palette[n])+(n==3||n==5?2500*m:0);if(d<best){best=d;ink=n;}}
            }
        }
        return ink;
    }
    /** Cool, dark scenes with mixed cyan and violet illumination. Preserve
     * real snow/stars and warm material; damp isolated high-energy ink
     * excursions without replacing the calibrated Ideal palette. */
    static boolean acceptsCoolNight(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,cyan=0,blue=0,coolDark=0,violet=0,gold=0,red=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(l<100&&b-r>8&&b-g>3)coolDark++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*dark>=15L*n&&100L*dark<=65L*n&&100L*bright>=2L*n&&100L*bright<=22L*n
            &&100L*cyan>=15L*n&&100L*blue>=10L*n&&100L*coolDark>=20L*n&&100L*violet>=3L*n
            &&100L*gold<5L*n&&100L*red<7L*n&&100L*green<10L*n;
    }
    /** Deep navy tonal range: a predominantly dark, low-key blue scene
     * without dominant cyan, warm lighting, or saturated violet. The
     * physical six-ink palette is unchanged. */
    static boolean acceptsDeepNavy(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,cyan=0,blue=0,coolDark=0,violet=0,gold=0,red=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l<35)deep++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(l<100&&b-r>8&&b-g>3)coolDark++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*dark>=55L*n&&100L*dark<=85L*n&&100L*deep>=25L*n&&100L*deep<=70L*n
            &&100L*bright<=15L*n&&100L*muted>=35L*n&&100L*coolDark>=45L*n&&100L*blue>=15L*n&&100L*cyan<=25L*n
            &&100L*violet<25L*n&&100L*gold<4L*n&&100L*red<5L*n&&100L*green<7L*n;
    }
    /** Moderate-to-dark mixed warm/cool illumination: retain golden
     * source highlights and reduce conspicuous shadow pigment excursions.
     * This applies only to ordinary light-based shadow scenes. */
    static boolean acceptsWarmBeam(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,blue=0,coolDark=0,gold=0,red=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(l<100&&b-r>8&&b-g>3)coolDark++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*dark>=20L*n&&100L*dark<=70L*n&&100L*bright>=5L*n&&100L*bright<=35L*n
            &&100L*coolDark>=20L*n&&100L*blue>=10L*n&&100L*cyan>=8L*n&&100L*red>=3L*n
            &&100L*gold>=2L*n&&100L*muted<=65L*n&&100L*green<15L*n;
    }
    static float warmBeamGoldMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-b-12)/30f)*ramp((r-g+2)/16f)*ramp((100-(r-g))/35f)*ramp((y-85)/40f)*ramp((250-y)/30f);
    }
    static int warmBeamTarget(int target,int c,int[][] palette,float m){
        int r=c>>16&255,g=c>>8&255,b=c&255,l=target>>16&255,u=target>>8&255,z=target&255;
        float mix=.035f*m,blue=ramp((b-r+2)/28f),cyan=ramp((g-r-3)/24f)*ramp((g-b+20)/40f)*.36f;
        float pu=palette[0][1]+blue*(palette[4][1]-palette[0][1]),pv=palette[0][2]+blue*(palette[4][2]-palette[0][2]);
        pu+=cyan*(palette[5][1]-pu);pv+=cyan*(palette[5][2]-pv);
        float gold=warmBeamGoldMask(c),fg=(.12f+.06f*2)*gold;
        return Ultra.rgb(Render.clip(Math.round(l+4f*m)),Render.clip(Math.round(u+(pu-u)*mix+(palette[2][1]-u)*fg)),
            Render.clip(Math.round(z+(pv-z)*mix+(palette[2][2]-z)*fg)));
    }
    static float deepNavyMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255;
        return coolNightMask(c)*(1-.88f*ramp((g-r-8)/20f)*ramp((28-(b-g))/20f));
    }
    static float coolNightMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float m=Math.max(ramp((22-Cartoon.spread(r,g,b))/18f),ramp((g-r+8)/17f)*ramp((b-r+10)/18f))*ramp((140-y)/56f);
        float violet=ramp((b-g-3)/14f)*ramp((b-r+6)/14f)*ramp((r-g+7)/16f)*ramp((145-y)/55f);
        return Math.max(m,violet);
    }
    static int coolNightTarget(int target,int c,int[][] palette,float m){return coolNightTarget(target,c,palette,m,false);}
    static int coolNightTarget(int target,int c,int[][] palette,float m,boolean deepNavy){
        if(m<=0)return target;
        int r=c>>16&255,g=c>>8&255,b=c&255,l=target>>16&255,u=target>>8&255,z=target&255;
        float mix=(deepNavy?.045f:.035f)*m,blue=ramp((b-r+2)/28f),cyan=ramp((g-r-3)/24f)*ramp((g-b+20)/40f)*.36f;
        float pu=palette[0][1]+blue*(palette[4][1]-palette[0][1]),pv=palette[0][2]+blue*(palette[4][2]-palette[0][2]);
        pu+=cyan*(palette[5][1]-pu);pv+=cyan*(palette[5][2]-pv);
        return Ultra.rgb(Render.clip(Math.round(l+(deepNavy?8f*m*ramp((Quality.luma(c)-5)/20f):4f*m))),Render.clip(Math.round(u+(pu-u)*mix)),Render.clip(Math.round(z+(pv-z)*mix)));
    }
    static int protectCoolNight(int ink,int c,float[] rgb,int[][] palette,float m){return protectCoolNight(ink,c,rgb,palette,m,false);}
    static int protectCoolNight(int ink,int c,float[] rgb,int[][] palette,float m,boolean deepNavy){
        if((ink!=1&&ink!=2&&ink!=3&&ink!=5)||m<=0)return ink;
        int r=c>>16&255,g=c>>8&255,y=Quality.luma(c);
        float yellow=(deepNavy?90000:34000)*m,white=(deepNavy?40000:27000)*m*ramp((125-y)/35f),green=9000*m,red=4000*m*ramp((g-r+8)/16f);
        float best=Float.MAX_VALUE;int chosen=ink;
        for(int n=0;n<6;n++){
            if(n==1&&ink!=1)continue;
            float d=distance(rgb,palette[n])+(n==2?yellow:n==1?white:n==5?green:n==3?red:0);
            if(d<best){best=d;chosen=n;}
        }
        return chosen;
    }
    /** Warm, dark textured compositions: low-luminance neutral fabric
     * needs high-energy ink regulation without removing genuine gold,
     * warm hair, coloured seams or illuminated highlights. */
    static boolean acceptsWarmFabric(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,skin=0,red=0,gold=0,green=0,blue=0,cyan=0,warm=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
                if(l<65)dark++;
                if(l<35)deep++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(l<105&&r-b>9&&g-b>3)warm++;
            }
        }
        if(n==0||100L*dark<35L*n||100L*dark>75L*n||100L*deep<12L*n||100L*deep>55L*n
            ||100L*bright<4L*n||100L*bright>30L*n||100L*muted<45L*n||100L*muted>82L*n
            ||100L*skin<5L*n||100L*red<12L*n||100L*warm<9L*n||100L*gold>22L*n
            ||100L*green>=8L*n||100L*blue>=8L*n||100L*cyan>=18L*n)return false;
        int texture=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int i=y*w+x,c=src[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
                if(l<=25||l>=240)continue;
                int gap=0;
                for(int j=0;j<4;j++){
                    int z=src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];
                    gap=Math.max(gap,Math.max(Math.abs(r-(z>>16&255)),Math.max(Math.abs(g-(z>>8&255)),Math.abs(b-(z&255)))));
                }
                if(gap>25)texture++;
            }
        }
        return 100L*texture>=15L*n&&100L*texture<=55L*n;
    }
    static int protectWarmFabric(int ink,int c,float[] rgb,int[][] palette){return protectWarmFabric(ink,c,rgb,palette,false);}
    static int protectWarmFabric(int ink,int c,float[] rgb,int[][] palette,boolean forestTexture){
        if(ink==0||ink==3)return ink;
        int r=c>>16&255,g=c>>8&255,b=c&255,yy=Quality.luma(c);
        float neutral=ramp((20-Cartoon.spread(r,g,b))/18f);
        float cool=Math.max(neutral,ramp((g-r+8)/17f)*ramp((b-r+10)/18f))*ramp((125-yy)/45f);
        float warm=ramp((r-b-6)/22f)*ramp((g-b-1)/15f)*ramp((135-yy)/65f);
        float skin=ramp((r-g-5)/15f)*ramp((45-r+g)/15f)*ramp((g-b+7)/18f)*ramp((39-g+b)/20f)*ramp((yy-90)/35f);
        float gold=ramp((g-b-12)/20f)*ramp((yy-90)/35f),wm=Math.max(warm,.5f*skin)*(1-.95f*gold);
        float white=48000*ramp((85-yy)/35f),yellow=18000*cool,blue=(forestTexture?12000:8000)*wm,green=4000*cool;
        if(forestTexture){
            float leaf=ramp((g-r+1)/16f)*ramp((g-b-1)/15f);
            float bark=ramp((r-g-1)/15f)*ramp((r-b-7)/20f)*ramp((125-yy)/55f);
            green+=12000*bark*(1-.95f*leaf);
        }
        float penalty=ink==1?white:ink==2?yellow:ink==4?blue:green;
        if(penalty<=0)return ink;
        float best=distance(rgb,palette[ink])+penalty;int pick=ink;
        for(int n=0;n<6;n++)if(n!=1||ink==1){
            float d=distance(rgb,palette[n])+(n==1?white:n==2?yellow:n==4?blue:n==5?green:0);
            if(d<best){best=d;pick=n;}
        }
        return pick;
    }
    /** Shaded, muted vegetation and textured natural materials. A local
     * bark mask avoids reducing real leaf chroma while regulating isolated
     * paper-white and false warm/cool pigment excursions in dim surfaces. */
    static boolean acceptsForestTexture(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,skin=0,red=0,gold=0,green=0,blue=0,cyan=0,warm=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
                if(l<65)dark++;
                if(l<35)deep++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(l<105&&r-b>9&&g-b>3)warm++;
            }
        }
        if(n==0||100L*dark<15L*n||100L*dark>70L*n||100L*deep>35L*n||100L*bright>30L*n
            ||100L*muted<75L*n||100L*skin>15L*n||100L*red>15L*n||100L*gold>12L*n
            ||100L*green<5L*n||100L*green>35L*n||100L*blue>8L*n||100L*cyan>10L*n||100L*warm<15L*n)return false;
        int texture=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int i=y*w+x,c=src[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
                if(l<=25||l>=240)continue;
                int gap=0;
                for(int j=0;j<4;j++){
                    int z=src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];
                    gap=Math.max(gap,Math.max(Math.abs(r-(z>>16&255)),Math.max(Math.abs(g-(z>>8&255)),Math.abs(b-(z&255)))));
                }
                if(gap>25)texture++;
            }
        }
        return 100L*texture>=20L*n&&100L*texture<=70L*n;
    }
    /** Smooth, shaded blue-grey midtones in predominantly dark cool
     * compositions. Suppress isolated dark pigment dots only on suitable
     * surfaces, not genuine near-black cloth folds or saturated effects. */
    static float satinMask(int c,int edge){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((y-70)/22f)*ramp((149-y)/38f)*ramp((b-g-5)/12f)*ramp((b-r-2)/18f)
            *ramp((g-r+14)/18f)*ramp((60-Cartoon.spread(r,g,b))/30f)*ramp((32-edge)/26f);
    }
    static boolean acceptsSatinMidtone(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,blue=0,violet=0,gold=0,red=0,green=0,coolDark=0,satin=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(l<100&&b-r>8&&b-g>3)coolDark++;
                if(satinMask(c,0)>.3f)satin++;
            }
        }
        return n>0&&100L*dark>=55L*n&&100L*bright<=15L*n&&100L*muted>=35L*n
            &&100L*blue>=15L*n&&100L*coolDark>=45L*n&&100L*cyan<=32L*n&&100L*violet<12L*n
            &&100L*gold<6L*n&&100L*red<8L*n&&100L*green<8L*n&&400L*satin>=n;
    }
    /** Project a local midtone onto black, blue, red and paper white.
     * Least-squares coefficients correspond to the simulated Studio.PAPER
     * hue basis; convert the proportions to Ideal coordinates and feather
     * only the local target, leaving the independent LUT untouched. */
    static int satinTarget(int target,int c,int[][] palette,float satin){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        int ll=target>>16&255,u=target>>8&255,z=target&255;
        float black=ramp((87-yy)/23f)*.32f;
        float rr=(r-black*48)/(1-black)-64,gg=(g-black*48)/(1-black)-88,bb=(b-black*48)/(1-black)-128;
        float red=Math.max(0,.00545211f*rr-.00288292f*gg-.00500271f*bb);
        float white=Math.max(0,.0021307f*rr+.00301132f*gg+.00259947f*bb);
        float norm=Math.max(1,red+white);red/=norm;white/=norm;float blue=1-red-white;
        float m0=black*palette[0][0]+(1-black)*(red*palette[3][0]+white*palette[1][0]+blue*palette[4][0]);
        float m1=black*palette[0][1]+(1-black)*(red*palette[3][1]+white*palette[1][1]+blue*palette[4][1]);
        float m2=black*palette[0][2]+(1-black)*(red*palette[3][2]+white*palette[1][2]+blue*palette[4][2]);
        float sm=(.90f+.035f*2)*satin;
        return Ultra.rgb(Render.clip(Math.round(ll+(m0-ll)*sm+1.5f*satin)),Render.clip(Math.round(u+(m1-u)*sm)),Render.clip(Math.round(z+(m2-z)*sm)));
    }
    static int protectSatinInk(int ink,float[] rgb,int[][] palette,float satin){
        if(satin<=0||ink==4)return ink;
        float black=48000*satin,white=6000*satin,best=Float.MAX_VALUE;int chosen=ink;
        for(int n=0;n<6;n++){
            if(n==2||n==5&&satin>.45f)continue;
            float d=distance(rgb,palette[n])+(n==0?black:n==1?white:n==3?6000*satin:n==5?85000*satin:0);
            if(d<best){best=d;chosen=n;}
        }
        return chosen;
    }
    /** Predominantly blue twilight with dim but structured midtones.
     * Bright, predominantly cyan/teal, violet and warm scenes stay on
     * their existing calibrated routes. */
    static boolean acceptsBlueTwilight(int[]src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,blue=0,cyan=0,cool=0,violet=0,gold=0,red=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
                if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(l<100&&b-r>8&&b-g>3)cool++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*dark>=45L*n&&100L*deep>=15L*n&&100L*deep<=55L*n&&100L*bright<=4L*n
            &&100L*blue>=50L*n&&100L*cyan>=25L*n&&100L*cyan<=65L*n&&100L*cool>=55L*n&&100L*violet<=8L*n
            &&100L*gold<2L*n&&100L*red<4L*n&&100L*green<6L*n;
    }
    // Require blue dominance over the cyan axis, feathering at the
    // luminance and hue boundaries to preserve warm fabric and true black.
    static float blueTwilightMask(int c){
         int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
         return ramp((b-r-5)/20f)*ramp((b-g-2)/14f)*ramp((130-y)/30f)*ramp((y-5)/18f)*ramp((b-g-1.4f*Math.max(0,g-r))/15f);
    }

    /** Project onto the simulated black-to-blue pigment axis, preserve a
     * small rising blue floor in deep shades, and allow a gradual white
     * shoulder only in brighter source-blue regions. Convert the resulting
     * proportions to Ideal spectral coordinates without changing its LUT. */
    static int blueTwilightTarget(int t,int c,int[][]pal,float m){
       int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
       float f=0.95f*m;
       float a=Math.max(0,Math.min(1,(16f*(r-48)+40f*(g-48)+80f*(b-48))/8256f*0.95f));
       a=Math.max(a,0.5f*ramp((y-12)/40f));
       float white=Math.max(0,Math.min(.3f,(y-80f)/160f));
       int l=t>>16&255,u=t>>8&255,z=t&255;
       return Ultra.rgb(Render.clip(Math.round(l+((1-white)*(pal[0][0]+a*(pal[4][0]-pal[0][0]))+white*pal[1][0]-l)*f)),
          Render.clip(Math.round(u+((1-white)*(pal[0][1]+a*(pal[4][1]-pal[0][1]))+white*pal[1][1]-u)*f)),
          Render.clip(Math.round(z+((1-white)*(pal[0][2]+a*(pal[4][2]-pal[0][2]))+white*pal[1][2]-z)*f)));
    }
    static int protectBlueTwilight(int ink,int c,float[]rgb,int[][]pal,float m){
        int y=Quality.luma(c);
        if(ink==1&&y<64)ink=IdealTone.protectWhite(ink,y,rgb,pal,16);
        if(m<=0||ink==0||ink==4)return ink;
        float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){
            if(k==1&&y<64)continue;
            float d=distance(rgb,pal[k])+(k==1?45000f*m*ramp((100-y)/30f):k==2?90000f*m:k==3?90000f*.6f*m:k==5?90000f*.8f*m:0);
            if(d<best){best=d;p=k;}
        }
        return p;
    }
    // Mixed shaded foliage, warm earth and rust: local targets remain hue-specific.
    static boolean acceptsShadedFoliage(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,gold=0,red=0,green=0,blue=0,cyan=0,warm=0,texture=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
                if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(l<105&&r-b>9&&g-b>3)warm++;
                if(l>25&&l<240){
                    int gap=0;for(int j=0;j<4;j++){
                        int z=src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];
                        gap=Math.max(gap,Math.max(Math.abs(r-(z>>16&255)),Math.max(Math.abs(g-(z>>8&255)),Math.abs(b-(z&255)))));
                    }if(gap>25)texture++;
                }
            }
        }
        return n>0&&100L*dark>=20L*n&&100L*dark<=70L*n&&100L*bright<=20L*n
            &&100L*muted>=25L*n&&100L*muted<=70L*n&&100L*gold>=8L*n&&100L*gold<=40L*n
            &&100L*red>=2L*n&&100L*red<=30L*n&&100L*green>=3L*n&&100L*green<=28L*n
            &&100L*cyan<=10L*n&&100L*blue<=8L*n&&100L*warm>=15L*n&&100L*texture>=25L*n;
    }
    static float shadedLeafMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-r+22)/27f)*ramp((g-b-5)/20f)*ramp((y-15)/35f)*ramp((185-y)/40f);
    }
    static float shadedRustMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g-20)/25f)*ramp((r-b-20)/25f)*ramp((g-b-5)/20f)*ramp((80-(r-g))/25f)*ramp((y-40)/40f)*ramp((182-y)/35f);
    }
    static int shadedLeafTarget(int t,int c,int[][]pal,float m){
        int r=c>>16&255,g=c>>8&255;
        float yellow=ramp((r-g+20)/45f),f=0.1f*m;
        int l=t>>16&255,u=t>>8&255,z=t&255;
        float pu=(1-yellow)*pal[5][1]+yellow*pal[2][1],pv=(1-yellow)*pal[5][2]+yellow*pal[2][2];
        return Ultra.rgb(l,Render.clip(Math.round(u+(pu-u)*f)),Render.clip(Math.round(z+(pv-z)*f)));
    }
    // Project warm mineral hues toward a bounded black/red/yellow/white mixture.
    static int shadedRustTarget(int t,int c,int[][]pal,float m){
        float r=(c>>16&255)-48,g=(c>>8&255)-48,b=(c&255)-48;
        float red=Math.max(0,.00892857f*r-.01116071f*g+.00223214f*b);
        float gold=Math.max(0,.0078125f*(g-b));
        float white=Math.max(0,-.00811688f*r+.00304383f*g+.00618912f*b);
        float norm=Math.max(1,red+gold+white);red/=norm;gold/=norm;white/=norm;float black=1-red-gold-white,f=0.35f*m;
        int mapped=0;for(int k=0;k<3;k++){
            float p=pal[0][k]*black+pal[1][k]*white+pal[2][k]*gold+pal[3][k]*red;int z=t>>(16-8*k)&255;
            mapped=(mapped<<8)|Render.clip(Math.round(z+(p-z)*f));
        }return mapped|0xff000000;
    }
    static int protectShadedFoliage(int ink,int c,float[]rgb,int[][]pal,float leaf,float rust){
        int y=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        float cool=Math.max(ramp((20-Cartoon.spread(r,g,b))/18f),ramp((b-r+6)/18f)*ramp((b-g+4)/15f))*ramp((112-y)/40f)*(1-.90f*leaf);
        float yellow=4000f*cool,green=1400.0f*cool+1400.0f*rust,red=1000.0f*leaf+1000.0f*cool*ramp((g-r+8)/16f),blue=1800.0f*Math.max(leaf,rust);
        if((ink!=0&&ink!=1&&ink!=4&&(yellow>0||green>0||red>0||blue>0))||(ink==4&&blue>0)){
            float best=Float.MAX_VALUE;int p=ink;for(int k=0;k<6;k++){
                float d=distance(rgb,pal[k])+(k==2?yellow:k==5?green:k==3?red:k==4?blue:0);
                if(k==1&&y<68)continue;
                if(d<best){best=d;p=k;}
            }ink=p;
        }
        return IdealTone.protectWhite(ink,y,rgb,pal,16);
    }
    // Smooth, low-chroma cool fabric and pale violet folds in mixed-light scenes.
    static boolean acceptsPaleFabric(int[]src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,pale=0,violet=0,skin=0,cyan=0,blue=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
                if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(l>95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38)skin++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(l>=125&&l<230&&b-r>=-4&&b-g>=3&&r-g<=27&&Cartoon.spread(r,g,b)<50)pale++;
            }
        }
        return n>0&&100L*dark>=15L*n&&100L*dark<=55L*n&&100L*bright>=10L*n&&100L*bright<=55L*n
            &&100L*muted>=55L*n&&100L*muted<90L*n&&100L*pale>=5L*n
            &&100L*violet>=3L*n&&100L*skin>=6L*n&&100L*cyan<=22L*n&&100L*blue<=25L*n;
    }
    static float paleFabricMask(int c,int edge){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((y-82)/36f)*ramp((242-y)/20f)*ramp((b-r+7)/12f)*ramp((b-g+2)/9f)
            *ramp((35-(r-g))/15f)*ramp((65-Cartoon.spread(r,g,b))/30f)*ramp((38-edge)/30f);
    }
    // Project light lavender toward a bounded white/red/blue mixture in Ideal coordinates.
    static int paleFabricTarget(int t,int c,int[][]pal,float m){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float black=0.05f*ramp((120-y)/38f);
        float rr=(r-black*48)/(1-black)-64,gg=(g-black*48)/(1-black)-88,bb=(b-black*48)/(1-black)-128;
        float red=Math.max(0,.00545211f*rr-.00288292f*gg-.00500271f*bb);
        float white=Math.max(0,.0021307f*rr+.00301132f*gg+.00259947f*bb);
        float norm=Math.max(1,red+white);red/=norm;white/=norm;float blue=1-red-white;
        float f=0.45f*m;
        int z=0;for(int k=0;k<3;k++){
            float t0=t>>(16-8*k)&255,p=black*pal[0][k]+(1-black)*(red*pal[3][k]+white*pal[1][k]+blue*pal[4][k]);
            z=(z<<8)|Render.clip(Math.round(t0+(p-t0)*f));
        }return z|0xff000000;
    }
    static int protectPaleFabric(int ink,int c,float[]rgb,int[][]pal,float m){
        if(m<=0||ink==1||ink==4)return ink;
        int y=Quality.luma(c);
        float bk=75000f*m*ramp((y-90)/32f),stray=12000f*m;
        float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){
            float d=distance(rgb,pal[k])+(k==0?bk:(k==2||k==5)?stray:k==3?stray*.12f:0);
            if(d<best){best=d;p=k;}
        }return p;
    }
    /** Muted neutral tonal structure with a substantial light/shadow range.
     * This is restricted to the existing white-guard transport; saturated
     * foliage, warm skin and blue material keep their established routes. */
    static boolean acceptsNeutralStone(int[] src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,neutral=0,muted=0,blue=0,cyan=0,red=0,green=0,gold=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);n++;
            if(l<65)dark++;if(l>185)bright++;if(span<12)neutral++;if(span<38)muted++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;if(r-g>7&&g-b>17&&l>100)gold++;
        }}
        return n>0&&100L*dark>=20L*n&&100L*dark<=55L*n&&100L*bright>=8L*n&&100L*bright<=35L*n
            &&100L*neutral>=30L*n&&100L*muted>=85L*n&&100L*blue<10L*n&&100L*cyan<12L*n
            &&100L*red<8L*n&&100L*green<8L*n&&100L*gold<10L*n;
    }
    static float neutralStoneMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,yy=Quality.luma(c);
        return ramp((42-Cartoon.spread(r,g,b))/30f)*ramp((yy-35)/30f)*ramp((247-yy)/35f);
    }
    /** Blend toward a black/white spectral ray with small permitted
     * sage, yellow or blue contributions only where the source needs them.
     * The continuous shadow taper protects the deep-black floor. */
    static int neutralStoneTarget(int target,int c,int[][] palette,float rock){
        int r=c>>16&255,g=c>>8&255,b=c&255,yy=Quality.luma(c);
        float gr=Math.max(0,Math.min(.24f,(g-r)/45f))*.65f;
        float ye=Math.max(0,Math.min(.16f,(g-b-40*gr)/130f))*.65f;
        float bl=Math.max(0,Math.min(.22f,(b-g)/50f))*.65f;
        float wh=Math.max(0,Math.min(1-gr-ye-bl,(yy-48-52*gr-143*ye-38*bl)/176f));
        int z=0;float mix=.75f*rock;
        for(int k=0;k<3;k++){
            float u=target>>(16-8*k)&255,pig=palette[0][k]*(1-wh-gr-ye-bl)+wh*palette[1][k]+gr*palette[5][k]+ye*palette[2][k]+bl*palette[4][k];
            z=(z<<8)|Render.clip(Math.round(u+(pig-u)*mix));
        }
        return z|0xff000000;
    }
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route){return raster(pixels,ideal,light,route,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route,boolean guard){return raster(pixels,ideal,light,route,guard,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route,boolean guard,boolean coolNight){return raster(pixels,ideal,light,route,guard,coolNight,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route,boolean guard,boolean coolNight,boolean deepNavy){return raster(pixels,ideal,light,route,guard,coolNight,deepNavy,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route,boolean guard,boolean coolNight,boolean deepNavy,boolean warmBeam){return raster(pixels,ideal,light,route,guard,coolNight,deepNavy,warmBeam,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route,boolean guard,boolean coolNight,boolean deepNavy,boolean warmBeam,boolean warmFabric){return raster(pixels,ideal,light,route,guard,coolNight,deepNavy,warmBeam,warmFabric,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route,boolean guard,boolean coolNight,boolean deepNavy,boolean warmBeam,boolean warmFabric,boolean forestTexture){return raster(pixels,ideal,light,route,guard,coolNight,deepNavy,warmBeam,warmFabric,forestTexture,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route,boolean guard,boolean coolNight,boolean deepNavy,boolean warmBeam,boolean warmFabric,boolean forestTexture,boolean satinMidtone){return raster(pixels,ideal,light,route,guard,coolNight,deepNavy,warmBeam,warmFabric,forestTexture,satinMidtone,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route,boolean guard,boolean coolNight,boolean deepNavy,boolean warmBeam,boolean warmFabric,boolean forestTexture,boolean satinMidtone,boolean shadedFoliage){return raster(pixels,ideal,light,route,guard,coolNight,deepNavy,warmBeam,warmFabric,forestTexture,satinMidtone,shadedFoliage,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route,boolean guard,boolean coolNight,boolean deepNavy,boolean warmBeam,boolean warmFabric,boolean forestTexture,boolean satinMidtone,boolean shadedFoliage,boolean paleFabric){return raster(pixels,ideal,light,route,guard,coolNight,deepNavy,warmBeam,warmFabric,forestTexture,satinMidtone,shadedFoliage,paleFabric,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route,boolean guard,boolean coolNight,boolean deepNavy,boolean warmBeam,boolean warmFabric,boolean forestTexture,boolean satinMidtone,boolean shadedFoliage,boolean paleFabric,boolean nightFabric){
        int w=FrameTools.width(pixels);
        if(light&&route==1&&coolNight&&!guard&&!deepNavy&&!warmBeam&&!warmFabric&&!forestTexture&&!satinMidtone&&!shadedFoliage&&!paleFabric&&!nightFabric
            &&IdealCoolKnit.accepts(pixels,w,pixels.length/w))return IdealCoolKnit.raster(pixels,ideal);
        return IdealYellowFeedback.select(pixels,p->rasterPass(p,ideal,light,route,guard,coolNight,deepNavy,warmBeam,warmFabric,forestTexture,satinMidtone,shadedFoliage,paleFabric,nightFabric,false),p->rasterPass(p,ideal,light,route,guard,coolNight,deepNavy,warmBeam,warmFabric,forestTexture,satinMidtone,shadedFoliage,paleFabric,nightFabric,true));
    }
    private static byte[] rasterPass(int[] pixels,Panel ideal,boolean light,int route,boolean guard,boolean coolNight,boolean deepNavy,boolean warmBeam,boolean warmFabric,boolean forestTexture,boolean satinMidtone,boolean shadedFoliage,boolean paleFabric,boolean nightFabric,boolean yellowFeedback){
        // Keep the selected parent transport for other materials in the scene.
        boolean twilight=route==6||route==7;
        int w=FrameTools.width(pixels),h=pixels.length/w;
        boolean stone=light&&route==0&&guard&&!coolNight&&!deepNavy&&!warmBeam&&!warmFabric&&!forestTexture&&!satinMidtone&&!shadedFoliage&&!paleFabric&&!nightFabric&&acceptsNeutralStone(pixels,w,h);
        if(twilight)route=route==6?2:0;
        // Only unclaimed ordinary/guarded shadow transports use the mixed-light refinement.
        if(light&&((route==1&&!guard)||(route==0&&guard))&&!coolNight&&!deepNavy&&!warmBeam&&!warmFabric&&!forestTexture&&!satinMidtone&&!shadedFoliage&&!paleFabric&&!nightFabric&&IdealLight.acceptsMixedSnow(pixels,w,h))return IdealLight.mixedSnowRaster(pixels,ideal,w,h);
        if(light&&route==1&&!guard&&!coolNight&&!deepNavy&&!warmBeam&&!warmFabric&&!forestTexture&&!satinMidtone&&!shadedFoliage&&!paleFabric&&!nightFabric&&IdealLight.acceptsStormMix(pixels,w,h))return IdealLight.stormRaster(pixels,ideal,w,h,true);
        // This supplements only the ordinary unclaimed light/shadow paths.
        // Keep the parent compensation for dark cloth and other materials.
        boolean evening=light&&!twilight&&(route==0||route==1)&&!guard&&!coolNight&&!deepNavy&&!warmBeam&&!warmFabric&&!forestTexture&&!satinMidtone&&!shadedFoliage&&!paleFabric&&!nightFabric&&IdealLight.acceptsEveningBlue(pixels,w,h);
        if(light&&route==1&&!guard&&!coolNight&&!deepNavy&&!warmBeam&&!warmFabric&&!forestTexture&&!satinMidtone&&!shadedFoliage&&!paleFabric&&!nightFabric&&!evening
            &&acceptsWarmBuiltMaterial(pixels,w,h))route=5;
        byte[] raw=new byte[pixels.length/2];
        float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],target=ideal.mapped(light||route==3?IdealLight.target(c):c),key=0;
                int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
                float rock=stone?neutralStoneMask(c):0;
                if(rock>0)target=neutralStoneTarget(target,c,palette,rock);
                float f=MASK[yy],cool=ramp((b-r-5)/15f)*ramp((b-g-2)/10f);
                float compensation=forestTexture?10:route==3?18:route==2?12+4*cool*DIM[yy]:route==5?9:12;
                float lift=route>0?compensation*D1[yy]*D2[yy]:0;
                float m=warmBeam?coolNightMask(c)*(.30f+.20f*2):deepNavy?deepNavyMask(c):coolNight?coolNightMask(c):0;
                if(warmBeam)target=warmBeamTarget(target,c,palette,m);
                else if(coolNight||deepNavy)target=coolNightTarget(target,c,palette,m,deepNavy);
                float sky=evening?IdealLight.duskBlueMask(c)*ramp((yy-45)/30f):0;
                // A strong blue/white ray can form visible repeated lines in
                // saturated midtone sky. Feather its blend before quantization.
                float skyStrength=evening?1-.5f*ramp((b-g-45)/15f)*ramp((yy-90)/25f)*ramp((210-yy)/40f):1;
                float violetSky=evening?IdealLight.duskVioletMask(c):0;
                float warmGlow=evening?IdealLight.warmGlintMask(c)*0.8f:0;
                if(sky>0)target=IdealLight.duskBlueTarget(target,c,palette,sky*skyStrength);
                if(violetSky>0)target=IdealLight.duskVioletTarget(target,c,palette,violetSky);
                if(warmGlow>0)target=IdealLight.eveningGlintTarget(target,c,palette,warmGlow);
                float blueNight=twilight?blueTwilightMask(c):0;
                if(blueNight>0){target=blueTwilightTarget(target,c,palette,blueNight);lift*=1-blueNight;}
                float leaf=shadedFoliage?shadedLeafMask(c):0,rust=shadedFoliage?shadedRustMask(c):0;
                if(leaf>0)target=shadedLeafTarget(target,c,palette,leaf);if(rust>0)target=shadedRustTarget(target,c,palette,rust);
                float pale=0;
                if(paleFabric){
                    int g1=x>0&&x<w-1?Cartoon.distance(pixels[i-1],pixels[i+1]):0;
                    int g2=y>0&&y<h-1?Cartoon.distance(pixels[i-w],pixels[i+w]):0;
                    pale=paleFabricMask(c,Math.max(g1,g2));
                    if(pale>0)target=paleFabricTarget(target,c,palette,pale);
                }
                float nb=nightFabric?IdealGemPortrait.nightBlueMask(c):0,ng=nightFabric?IdealGemPortrait.nightGoldMask(c):0;
                if(nb>0)target=IdealGemPortrait.nightBlueTarget(target,c,palette,nb);if(ng>0)target=IdealGemPortrait.nightGoldTarget(target,c,palette,ng);
                float satin=0;
                if(satinMidtone){
                    int g1=x>0&&x<w-1?Cartoon.distance(pixels[i-1],pixels[i+1]):0;
                    int g2=y>0&&y<h-1?Cartoon.distance(pixels[i-w],pixels[i+w]):0;
                    satin=satinMask(c,Math.max(g1,g2));
                    if(satin>0)target=satinTarget(target,c,palette,satin);
                }
                float ym=yellowFeedback?IdealYellowFeedback.confidence(target,c,IdealYellowFeedback.mask(c)):0; if(ym>0)target=IdealYellowFeedback.target(target,c,palette,ym);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(target>>(16-8*k)&255)+row[q+k]+(k==0?lift:0)));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=ideal.choose(key);
                if(coolNight||deepNavy||warmBeam)ink=protectCoolNight(ink,c,rgb,palette,m,deepNavy);
                else if(warmFabric||forestTexture)ink=protectWarmFabric(ink,c,rgb,palette,forestTexture);
                else if(guard)ink=protectStrayInk(ink,c,rgb,palette);
                else if(route==3||route==4||route==5)ink=IdealTone.protectWhite(ink,yy,rgb,palette,4);
                if(satin>0)ink=protectSatinInk(ink,rgb,palette,satin);
                if(twilight)ink=protectBlueTwilight(ink,c,rgb,palette,blueNight);
                if(shadedFoliage)ink=protectShadedFoliage(ink,c,rgb,palette,leaf,rust);
                if(paleFabric){ink=protectPaleFabric(ink,c,rgb,palette,pale);ink=IdealTone.protectWhite(ink,yy,rgb,palette,16);}
                if(nightFabric)ink=IdealGemPortrait.protectNightFabric(ink,c,rgb,palette,nb,ng);
                if(evening)ink=IdealTone.protectWhite(IdealLight.protectBlueDusk(ink,c,rgb,palette,sky*skyStrength,violetSky),yy,rgb,palette,16);
                if(ym>0)ink=IdealYellowFeedback.choose(ink,c,rgb,palette,ym);
                if(!satinMidtone&&!paleFabric&&!nightFabric&&!evening&&!stone)pixels[i]=Photo.palette[ink];
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                float first=route==0?1:1-(route==5?.28f:.22f)*f,other=route==2?1-.05f*f*(.25f+.75f*cool):1;
                if(forestTexture)other*=1-(.02f+.025f)*f;
                else if(warmFabric)other*=1-.02f*f;
                else if(guard)other*=1-.08f*f;
                if(coolNight||deepNavy||warmBeam)other*=1-.12f*m;
                other*=1-.025f*satin;
                float compact=Math.max(Math.max((.20f+.10f)*satin,.45f*blueNight),0.15f*pale);
                if(stone){
                    int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(pixels[i-1],pixels[i+1]);
                    if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(pixels[i-w],pixels[i+w]));
                    compact=Math.max(compact,0.85f*rock*ramp((35-gap)/30f));
                }
                if(evening){
                    int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(pixels[i-1],pixels[i+1]);
                    if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(pixels[i-w],pixels[i+w]));
                    compact=Math.max(compact,0.7f*Math.max(sky,violetSky)*ramp((35-gap)/30f));
                }
                if(nightFabric&&nb>0){
                    int g1=x>0&&x<w-1?Cartoon.distance(pixels[i-1],pixels[i+1]):0,g2=y>0&&y<h-1?Cartoon.distance(pixels[i-w],pixels[i+w]):0;
                    compact=Math.max(compact,0.12f*nb*ramp((32-Math.max(g1,g2))/26f));
                }
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-compact);
                    float[] dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?first:other)*IdealYellowFeedback.transport(k,ym);
                }
                if(compact>0)for(int j=0;j<SATIN_COMPACT.length;j+=3){
                    int dx=dir*SATIN_COMPACT[j],dy=SATIN_COMPACT[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=SATIN_COMPACT[j+2]/4f*compact;float[] dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?first:other)*IdealYellowFeedback.transport(k,ym);
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        if(satinMidtone||paleFabric||nightFabric||evening||stone)for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
}
