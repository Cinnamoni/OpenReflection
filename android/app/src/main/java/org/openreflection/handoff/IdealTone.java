// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Scene-adaptive finishing in the Ideal LUT's own three-dimensional ink
 * coordinate system. The camera-derived RGB mixtures are not compatible
 * with this basis. Preserve the original LUT, selectors and full-strength
 * serpentine diffusion outside a mixed, cool, illuminated palette. */
final class IdealTone {
    private IdealTone(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){
        float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);
    }
    static int lift(int[] source,int w,int left,int top,int right,int bottom){
        return scene(source,w,left,top,right,bottom)&255;
    }
    static int cyanLift(int[] source,int w,int left,int top,int right,int bottom){
        return scene(source,w,left,top,right,bottom)>>>8;
    }
    // The low byte preserves the existing mixed-violet route; the high
    // byte carries the independent cyan-gradient route. One palette pass.
    static int scene(int[] source,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f));
        int n=0,blue=0,violet=0,warm=0,light=0,dark=0,cyan=0,teal=0,bright=0,red=0,muted=0;
        for(int y=top,row=0;y<bottom;y+=step,row++){
            FrameTools.checkpoint(y);
            int spanY=Math.min(step,bottom-y),phaseX=row%step,phaseY=(2*row)%spanY;
            for(int x=left,col=0;x<right;x+=step,col++){
                int sx=x+(right-x>=step?phaseX:(row+col)%(right-x)),sy=y+phaseY;
                if(++phaseX==step)phaseX=0;
                if(++phaseY==spanY)phaseY=0;
                int s=source[sy*w+sx],r=s>>16&255,g=s>>8&255,b=s&255,l=Quality.luma(s);
                n++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(r-g>10&&b-g>15&&l>45&&l<220)violet++;
                if(r-g>10&&r-b>8&&l>95&&l<230)warm++;
                if(l>175)light++;
                if(l<65)dark++;
                if(g-r>12&&b-r>12&&l>70)cyan++;
                if(g-r>5&&b-r>5&&l<140)teal++;
                if(l>185)bright++;
                if(r-g>25&&r-b>25&&l>30)red++;
                if(Cartoon.spread(r,g,b)<35)muted++;
            }
        }
        if(n==0)return 0;
        float bp=100f*blue/n,vp=100f*violet/n,wp=100f*warm/n,lp=100f*light/n,dp=100f*dark/n;
        float weight=Math.min(ramp((bp-18)/10),ramp((vp-27)/10));
        weight=Math.min(weight,Math.min(ramp((wp-5)/5),ramp((lp-8)/8)));
        weight=Math.min(weight,ramp((50-dp)/15));
        // Large, chromatic blue fills need less luminance lift than mixed
        // armor, pale gold, skin, rose light and lavender.
        int violetLift=Math.round((24-6*ramp((bp-45)/15))*weight);
        if(violetLift>0)return violetLift;
        // A cyan-dominant, broadly shaded gradient is often too dark in
        // the blue-green mixtures; avoid pure dark navy, sunny high-key
        // cyan and portraits with warm material. Smooth confidence at
        // the scene boundary rather than a hard color-table switch.
        float cp=100f*cyan/n,tp=100f*teal/n,hp=100f*bright/n,rp=100f*red/n,mp=100f*muted/n;
        float confidence=Math.min(ramp((cp-50)/15),ramp((tp-18)/15));
        confidence=Math.min(confidence,Math.min(ramp((hp-3)/10),ramp((57-hp)/20)));
        confidence=Math.min(confidence,Math.min(ramp((8-rp)/5),ramp((55-mp)/15)));
        // Deep blue-dominant images need less lift than true teal;
        // excessive lift can create coarser pigment clusters in navy.
        return Math.round((20-8*ramp((bp-45)/30))*confidence)<<8;
    }
    static int targetInput(int c,int lift){
        int y=Quality.luma(c);
        float delta=lift*ramp((y-66)/36f)*ramp((248-y)/40f);
        if(delta==0)return c;
        return Ultra.rgb(Render.clip(Math.round((c>>16&255)+delta)),
            Render.clip(Math.round((c>>8&255)+delta)),Render.clip(Math.round((c&255)+delta)));
    }
    static int cyanTargetInput(int c,int lift){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float mask=ramp((g-r-10)/24f)*ramp((b-r-10)/24f)*ramp((y-35)/25f)*ramp((240-y)/24f);
        if(mask==0||lift<=0)return c;
        float delta=lift*mask*ramp((y-60)/35f);
        // A small blue-opponent correction helps cyan without turning the
        // whole gradient into saturated blue or suppressing real greens.
        float cool=Math.round(lift*.22f)*mask;
        return Ultra.rgb(Render.clip(Math.round(r+delta)),Render.clip(Math.round(g+delta)),
            Render.clip(Math.round(b+delta+cool)));
    }
    private static float distance(float[] coordinates,int[] pigment){
        float d=0;
        for(int k=0;k<3;k++){float e=coordinates[k]-pigment[k];d+=e*e;}
        return d;
    }
    // White is a conspicuous reflective speck in dark colored material.
    // Use the closest remaining calibrated pigment; taper the extra cost
    // through luminance 68..88, leaving midtones and real glints intact.
    static int protectWhite(int pick,int y,float[] coordinates,int[][] palette,int lift){
        if(pick!=1||y>=88||lift<=0)return pick;
        float least=Float.MAX_VALUE;
        int best=0;
        for(int n=0;n<6;n++)if(n!=1){
            float d=distance(coordinates,palette[n]);
            if(d<least){least=d;best=n;}
        }
        float penalty=120000*ramp((88-y)/20f)*Math.min(1,lift/16f);
        return (lift>=16&&y<=68)||least-distance(coordinates,palette[1])<penalty?best:pick;
    }
    /** Highly blue-dominant mid-key artwork, distinct from cyan-dominant
     * gradients and existing sky/aurora specialists. Preserve the Ideal
     * LUT while fitting the blue-white axis and limiting stray warm ink. */
    static boolean saturatedBlue(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,blue=0,cyan=0,muted=0,dark=0,bright=0,red=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        return n>0&&100L*blue>=65L*n&&100L*cyan>=20L*n&&100L*cyan<80L*n&&100L*muted<=35L*n
            &&100L*dark<=25L*n&&100L*bright>=2L*n&&100L*red<5L*n&&100L*green<8L*n;
    }
    static float saturatedBlueMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-22)/38f)*ramp((b-g+8)/25f)*ramp((y-30)/35f)*ramp((250-y)/30f);
    }
    static int saturatedBlueTarget(int target,int c,int[][] palette,float m){
        if(m<=0)return target;
        int r=c>>16&255,g=c>>8&255,b=c&255,l=target>>16&255,u=target>>8&255,z=target&255;
        float green=ramp((g-r-12)/42f)*ramp((g-b+35)/44f)*.20f;
        float pu=palette[4][1]+green*(palette[5][1]-palette[4][1]),pv=palette[4][2]+green*(palette[5][2]-palette[4][2]),pl=palette[4][0]+green*(palette[5][0]-palette[4][0]);
        float f=Math.max(0,Math.min(1,(l-pl)/Math.max(1,palette[1][0]-pl)));
        pu+=f*(palette[1][1]-pu);pv+=f*(palette[1][2]-pv);
        float mix=.13f*m;
        return Ultra.rgb(Render.clip(Math.round(l+7f*m)),Render.clip(Math.round(u+(pu-u)*mix)),Render.clip(Math.round(z+(pv-z)*mix)));
    }
    static int protectSaturatedBlue(int pick,int c,float[] rgb,int[][] palette,float m){
        if(m<=0||(pick!=1&&pick!=2&&pick!=3&&pick!=5))return pick;
        int g=c>>8&255,b=c&255,y=Quality.luma(c);
        float least=Float.MAX_VALUE;int ink=pick;
        float penalty=11000*m;
        for(int n=0;n<6;n++){
            if(n==1&&pick!=1&&y<105)continue;
            float d=distance(rgb,palette[n])+(n==2?penalty*1.5f:n==3?penalty:n==5?penalty*.35f*ramp((b-g-5)/25f):n==1?12000*m*ramp((105-y)/30f):0);
            if(d<least){least=d;ink=n;}
        }
        return ink;
    }
    /** A saturated mixed violet/rose palette with a distinct warm sunlit
     * component. This refines only the existing nonzero violet-lift route;
     * cyan, shadow and other specialist paths remain isolated. */
    static boolean acceptsVioletSunset(int[] src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,violet=0,rose=0,blue=0,cyan=0,red=0,green=0,gold=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
            if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
            if(r-g>7&&g-b>17&&l>100)gold++;
        }}
        return n>0&&100L*dark>=6L*n&&100L*dark<=42L*n&&100L*bright>=6L*n&&100L*bright<=52L*n&&100L*muted<40L*n
            &&100L*violet>=18L*n&&100L*rose>=20L*n&&100L*blue>=18L*n&&100L*cyan<12L*n
            &&100L*red>=10L*n&&100L*green<8L*n&&100L*gold>=2L*n;
    }
    static float sunsetPurpleMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-g-9)/22f)*ramp((r-g+2)/18f)*ramp((y-22)/28f)*ramp((245-y)/30f);
    }
    static float sunsetPinkMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g-18)/24f)*ramp((b-g+3)/18f)*ramp((r-b+5)/25f)*ramp((y-42)/35f)*ramp((245-y)/35f);
    }
    static float sunsetGoldMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-b-12)/35f)*ramp((r-g-2)/14f)*ramp((100-r+g)/35f)*ramp((y-88)/45f)*ramp((254-y)/25f);
    }
    /** Source hue controls the red/blue ray, with a little extra red for
     * genuinely pink material. Preserve real warm glints separately. */
    static int sunsetPurpleTarget(int target,int c,int[][]palette,float purple,float pink){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float strength=Math.max(.5f*purple,.25f*pink);
        float hue=Math.max(0,r-g)/(float)Math.max(1,b-g);
        float red=Math.max(.08f,Math.min(.98f,(24+40*hue)/(136+40*hue)+.2f*pink)),blue=1-red,ly=86+2*red;
        float y2=y+8f,wh=Math.max(0,Math.min(1,(y2-ly)/136f)),bk=Math.max(0,Math.min(1,(ly-y2)/38f));int z=0;
        for(int k=0;k<3;k++){float u=target>>(16-8*k)&255,v=wh*palette[1][k]+bk*palette[0][k]+(1-wh-bk)*(red*palette[3][k]+blue*palette[4][k]);z=(z<<8)|Render.clip(Math.round(u+(v-u)*strength));}
        return z|0xff000000;
    }
    static byte[] raster(int[] source,Panel ideal,int scene){return raster(source,ideal,scene,false);}
    static byte[] raster(int[] source,Panel ideal,int scene,boolean saturatedBlue){
        if(scene==256&&!saturatedBlue){int w=FrameTools.width(source);if(IdealLight.acceptsSnowDusk(source,w,source.length/w))return IdealLight.snowDuskRaster(source,ideal,w,source.length/w);if(IdealLight.acceptsStormMix(source,w,source.length/w))return IdealLight.stormRaster(source,ideal,w,source.length/w,false);}
        if(scene<=0)return ideal.raster(source,100,0);
        int lift=scene&255,cyan=scene>>>8,guard=Math.max(lift,cyan);
        int w=FrameTools.width(source),h=source.length/w;
        // High-key cool-violet materials may also enter through the low-light tone selector.
        if(lift>0&&cyan==0&&!saturatedBlue&&IdealHighKeyVivid.accepts(source,w,h))return IdealHighKeyVivid.raster(source,ideal);
        boolean violetSunset=lift>0&&cyan==0&&!saturatedBlue&&acceptsVioletSunset(source,w,h);
        byte[] raw=new byte[source.length/2];
        float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,p=(x+1)*3,c=source[i],target=ideal.mapped(cyan>0?cyanTargetInput(c,cyan):targetInput(c,lift)),key=0;
                int yy=Quality.luma(c);
                float purple=violetSunset?sunsetPurpleMask(c):0,pink=violetSunset?sunsetPinkMask(c):0;
                if(purple>0||pink>0)target=sunsetPurpleTarget(target,c,palette,purple,pink);
                float gold=violetSunset?sunsetGoldMask(c):0;
                if(gold>0){
                    int l=target>>16&255,u=target>>8&255,z=target&255;float f=.25f*gold;
                    target=Ultra.rgb(Render.clip(Math.round(l+6f*gold)),Render.clip(Math.round(u+(palette[2][1]-u)*f)),Render.clip(Math.round(z+(palette[2][2]-z)*f)));
                }
                float m=saturatedBlue?saturatedBlueMask(c):0;
                if(saturatedBlue)target=saturatedBlueTarget(target,c,palette,m);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(target>>(16-8*k)&255)+row[p+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int pick=protectWhite(ideal.choose(key),Quality.luma(c),rgb,palette,guard);
                if(saturatedBlue)pick=protectSaturatedBlue(pick,c,rgb,palette,m);
                float mask=Math.max(purple,pink);
                if(mask>0&&(pick==2||pick==5)){
                    float best=Float.MAX_VALUE;int alt=pick;
                    for(int k=0;k<6;k++){if(k==1&&yy<68)continue;float dd=distance(rgb,palette[k])+(k==2||k==5?6000.0f*mask:0);if(dd<best){best=dd;alt=k;}}
                    pick=alt==1?protectWhite(alt,yy,rgb,palette,guard):alt;
                }
                int gap=0;
                if(violetSunset){
                    if(x>0&&x<w-1)gap=Cartoon.distance(source[i-1],source[i+1]);
                    if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(source[i-w],source[i+w]));
                }else source[i]=Photo.palette[pick];
                float ff=.85f*mask*ramp((35-gap)/30f);
                raw[i/2]|=(byte)(Photo.codes[pick]<<((i&1)==0?4:0));
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-ff);
                    float[] dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[p+3*dx+k]+=(rgb[k]-palette[pick][k])*scale*(saturatedBlue&&k!=0?1-.08f*m:1);
                }
                if(ff>0)for(int j=0;j<COMPACT.length;j+=3){
                    int dx=dir*COMPACT[j],dy=COMPACT[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=COMPACT[j+2]/4f*ff;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[p+dx*3+k]+=(rgb[k]-palette[pick][k])*scale;
                }
            }
            float[] tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
        }
        if(violetSunset)for(int i=0;i<source.length;i++)source[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
}
