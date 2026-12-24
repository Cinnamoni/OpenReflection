// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Scene-adaptive finishing in the Ideal LUT's own three-dimensional ink
 * coordinate system. The camera-derived RGB mixtures are not compatible
 * with this basis. Preserve the original LUT, selectors and full-strength
 * serpentine diffusion outside a mixed, cool, illuminated palette. */
final class IdealTone {
    private IdealTone(){}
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
    static byte[] raster(int[] source,Panel ideal,int scene){
        if(scene<=0)return ideal.raster(source,100,0);
        int lift=scene&255,cyan=scene>>>8,guard=Math.max(lift,cyan);
        int w=FrameTools.width(source),h=source.length/w;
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
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(target>>(16-8*k)&255)+row[p+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int pick=protectWhite(ideal.choose(key),Quality.luma(c),rgb,palette,guard);
                source[i]=Photo.palette[pick];
                raw[i/2]|=(byte)(Photo.codes[pick]<<((i&1)==0?4:0));
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f;
                    float[] dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[p+3*dx+k]+=(rgb[k]-palette[pick][k])*scale;
                }
            }
            float[] tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
        }
        return raw;
    }
}
