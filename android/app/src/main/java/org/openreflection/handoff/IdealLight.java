// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Monotone, source-referred luminance compensation for the Ideal spectral
 * table. A bounded highlight shoulder addresses its darker mixed colors
 * without changing the independent LUT, shadow floor or ink diffusion.
 * Interpolate toward white to retain source hue through the shoulder. */
final class IdealLight {
    private IdealLight(){}
    private static final float[] MIX=new float[256];
    static {
        for(int y=0;y<255;y++){
            float delta=Math.min((8+12*ramp((y-140)/55f))*ramp((y-75)/55f),.68f*(255-y));
            MIX[y]=delta/(255-y);
        }
    }
    private static float ramp(float x){
        float t=Math.max(0,Math.min(1,x));
        return t*t*(3-2*t);
    }
    // Avoid altering low-key lighting, high-key gold and already vivid
    // warm/green artwork. These source distributions are susceptible to
    // lost color separation or visible pigment texture when brightened.
    // This decision uses the visible source, never artwork identity.
    static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f));
        int count=0,deep=0,dark=0,bright=0,gold=0,red=0,green=0,muted=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                count++;
                if(l<35)deep++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(Cartoon.spread(r,g,b)<38)muted++;
            }
        }
        if(count==0)return false;
        return !(100L*deep>45L*count&&100L*dark>55L*count)
            &&!(100L*bright>80L*count&&100L*gold>60L*count)
            &&!(100L*red>60L*count&&100L*muted<20L*count)
            &&!(100L*green>25L*count&&100L*muted<35L*count);
    }
    static int target(int c){
        float f=MIX[Quality.luma(c)];
        if(f==0)return c;
        int r=c>>16&255,g=c>>8&255,b=c&255;
        return Ultra.rgb(Render.clip(Math.round(r+(255-r)*f)),
            Render.clip(Math.round(g+(255-g)*f)),Render.clip(Math.round(b+(255-b)*f)));
    }
    /** Cool-dominant artwork with broad smooth material and warm reflected
     * light. Textured land- and cityscapes retain their original path. */
    static boolean acceptsCoolLantern(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,blue=0,cyan=0,skin=0,gold=0,red=0,green=0,flat=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(b-r>20&&b-g>12&&l>35)blue++;
            if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
        }}
        if(!(n>0&&100L*dark<18L*n&&100L*bright>=24L*n&&100L*bright<=65L*n
            &&100L*muted>=30L*n&&100L*muted<=75L*n&&100L*blue>=26L*n&&100L*cyan>=18L*n
            &&100L*skin>=6L*n&&100L*gold>=1L*n&&100L*gold<22L*n&&100L*red<15L*n&&100L*green<5L*n))return false;
        // Only classify texture on the relevant palette family.
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
            if(l<=45||l>=240)continue;
            int gap=0;
            for(int j=0;j<4;j++){
                int v=src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];
                gap=Math.max(gap,Math.max(Math.abs(r-(v>>16&255)),Math.max(Math.abs(g-(v>>8&255)),Math.abs(b-(v&255)))));
            }if(gap<10)flat++;
        }}
        return 100L*flat>=28L*n;
    }
    static float coolLanternMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-5)/20f)*ramp((b-g-2)/15f)*ramp((y-28)/25f)*ramp((252-y)/30f);
    }
    static int coolLanternTarget(int t,int c,int[][]pal,float m){
        float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float h=Math.max(-.6f,Math.min(2.5f,(r-g)/Math.max(1,b-g)));
        float red=Math.max(0,Math.min(.65f,(24+40*h)/(136+40*h))),blue=1-red;
        // Paper blue/red opponent ray; luminance is supplied by one
        // white or black shoulder rather than contrasting pigment pairs.
        float ly=86f+2f*red;
        
        float wh=Math.max(0,Math.min(1,(y-ly)/136f));
        float bk=Math.max(0,Math.min(1,(ly-y)/38f));
        float f=m;int z=0;
        for(int k=0;k<3;k++){
            float u=t>>(16-8*k)&255,p=wh*pal[1][k]+bk*pal[0][k]+(1-wh-bk)*(red*pal[3][k]+blue*pal[4][k]);
            z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));
        }return z|0xff000000;
    }
    static float lanternWarmMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-b-8)/20f)*ramp((r-g+8)/15f)*ramp((34-r+g)/20f)*ramp((y-135)/55f)*ramp((254-y)/22f);
    }
    static int lanternWarmTarget(int t,int c,int[][]pal,float m){
        float f=0.1f*m;int l=t>>16&255,u=t>>8&255,v=t&255;
        return Ultra.rgb(Render.clip(Math.round(l+3*m)),Render.clip(Math.round(u+(pal[2][1]-u)*f)),Render.clip(Math.round(v+(pal[2][2]-v)*f)));
    }
    static int protectLantern(int ink,int c,float[]rgb,int[][]pal,float m,float warm){
        if(m<=0&&warm<=0)return ink;
        int y=Quality.luma(c);float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){
            float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?35000f*m:k==5?35000f*.65f*m+12000*warm:
                k==3?35000f*.12f*m:k==0?12000f*m*ramp((y-90)/80f):k==4?12000*warm:0);
            if(d<best){best=d;p=k;}
        }return p;
    }
    /** Preserve genuinely warm near-white illumination; an achromatic
     * snow glint has no green-blue separation and is left unchanged. */
    static float warmGlintMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-b-16)/25f)*ramp((r-g+8)/15f)*ramp((26-r+g)/16f)*ramp((y-175)/40f);
    }
    static int warmGlintTarget(int t,int c,int[][]pal,float m){
        int g=c>>8&255,b=c&255;
        float ye=Math.max(0,Math.min(.8f,(g-b)/128f)),f=0.3f*m;int z=0;
        for(int k=0;k<3;k++){
            float u=t>>(16-8*k)&255,p=(1-ye)*pal[1][k]+ye*pal[2][k];
            z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));
        }return z|0xff000000;
    }
    /** Saturated blue twilight with some midtone detail and warm horizon.
     * Very dark night imagery and cyan-dominant skies retain their
     * established routes; the target is only the mid-key blue family. */
    static boolean acceptsBlueDusk(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,blue=0,cyan=0,violet=0,red=0,gold=0,green=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
            if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
        }}
        return n>0&&100L*dark>=18L*n&&100L*dark<=50L*n&&100L*bright>=n&&100L*bright<=15L*n&&100L*muted<22L*n
            &&100L*blue>=60L*n&&100L*cyan<25L*n&&100L*violet>=5L*n&&100L*violet<28L*n
            &&100L*red<18L*n&&100L*gold<10L*n&&100L*green<5L*n;
    }
    // Extend the blue/black paper ray to cool, low-key night skies with
    // bright local points, independently of the camera-derived profiles.
    static boolean acceptsStarryDusk(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,blue=0,cyan=0,violet=0,red=0,gold=0,green=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
            if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
        }}
        return n>0&&100L*dark>=40L*n&&100L*dark<=70L*n&&100L*deep<40L*n
            &&100L*bright>=n&&100L*bright<12L*n&&100L*muted<40L*n&&100L*blue>=45L*n
            &&100L*cyan<35L*n&&100L*violet<30L*n&&100L*red<18L*n&&100L*gold<10L*n&&100L*green<5L*n;
    }
    static float duskBlueMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-8)/30f)*ramp((b-g-4)/24f)*ramp((g-r+18)/22f)*ramp((y-8)/26f)*ramp((240-y)/45f);
    }
    static float duskVioletMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g-7)/20f)*ramp((b-g-5)/24f)*ramp((r-b+35)/40f)*ramp((b-r+12)/28f)*ramp((y-25)/32f)*ramp((248-y)/28f);
    }
    static int duskBlueTarget(int t,int c,int[][]pal,float m){return duskBlueTarget(t,c,pal,m,0);}
    static int duskBlueTarget(int t,int c,int[][]pal,float m,float lift){
        float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        // A continuous blue/black night shoulder keeps gradients; white
        // is introduced only in brighter source-blue regions.
        float amount=Math.max(0,Math.min(1,(y-26f+lift)/60f));
        float wh=Math.max(0,Math.min(.70f,(y-90)/140f));
        float bk=(1-amount)*(1-wh),bl=amount*(1-wh);
        float f=m;int z=0;
        for(int k=0;k<3;k++){
            float u=t>>(16-8*k)&255,p=bk*pal[0][k]+bl*pal[4][k]+wh*pal[1][k];
            z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));
        }return z|0xff000000;
    }
    static int duskVioletTarget(int t,int c,int[][]pal,float m){
        float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float h=Math.max(0,r-g)/Math.max(1,b-g);
        float red=Math.max(.08f,Math.min(.94f,(24+40*h)/(136+40*h))),blue=1-red,ly=86+2*red;
        float wh=Math.max(0,Math.min(1,(y-ly)/136f)),bk=Math.max(0,Math.min(1,(ly-y)/38f));
        float f=0.35f*m;int z=0;
        for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=bk*pal[0][k]+wh*pal[1][k]+(1-bk-wh)*(red*pal[3][k]+blue*pal[4][k]);z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));}
        return z|0xff000000;
    }
    static int protectBlueDusk(int ink,int c,float[]rgb,int[][]pal,float m,float violet){
        if(m<=0&&violet<=0)return ink;int y=Quality.luma(c);float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){
            float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?25000f*Math.max(m,violet):k==5?25000f*Math.max(m,violet):
                k==3?25000f*m*(1-violet):k==1?12000f*Math.max(m,violet)*ramp((112-y)/38f):0);
            if(d<best){best=d;p=k;}
        }return p;
    }
    static byte[] coolLanternRaster(int[]pixels,Panel ideal,int w,int h,boolean dusk){return coolLanternRaster(pixels,ideal,w,h,dusk,false);}
    static byte[] coolLanternRaster(int[]pixels,Panel ideal,int w,int h,boolean dusk,boolean starry){
        byte[] raw=new byte[pixels.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
        float starLift=starry?10f:0,starBoost=starry?16f:0;
        for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0,t=ideal.mapped(target(c));
                float m=dusk?duskBlueMask(c):coolLanternMask(c),warm=lanternWarmMask(c),violet=dusk?duskVioletMask(c):0;
                float star=0;if(starry&&x>1&&x<w-2&&y>1&&y<h-2){
                    float around=(Quality.luma(pixels[i-2])+Quality.luma(pixels[i+2])+Quality.luma(pixels[i-2*w])+Quality.luma(pixels[i+2*w]))*.25f;
                    star=ramp((yy-around-9)/25f)*ramp((yy-40)/28f);
                }
                if(m>0)t=dusk?duskBlueTarget(t,c,palette,m,(starLift+starBoost*star)*ramp((110-yy)/45f)):coolLanternTarget(t,c,palette,m);if(violet>0)t=duskVioletTarget(t,c,palette,violet);
                if(!dusk&&warm>0)t=lanternWarmTarget(t,c,palette,warm);
                float glint=dusk?0:warmGlintMask(c);if(glint>0)t=warmGlintTarget(t,c,palette,glint);if(glint>warm)warm=glint;
                for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));key=(key<<6)|((int)rgb[k]>>2);}
                int ink=IdealTone.protectWhite((dusk?protectBlueDusk(ideal.choose(key),c,rgb,palette,m,violet):protectLantern(ideal.choose(key),c,rgb,palette,m,warm)),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=dusk?0.4f*Math.max(m,violet)*ramp((35-Math.max(g1,g2))/30f):0.6f*Math.max(m,warm)*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;}
                if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;}
            }
            float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
    /** Extend the existing cool-material transport to shallow-shadow,
     * bright, mostly muted blue scenes, including pale winter cloth.
     * Dark low-key, strongly saturated and warm scenes remain separate. */
    static boolean acceptsCoolCloth(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,blue=0,cyan=0,gold=0,red=0,green=0,cool=0,flat=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
            if(l<100&&b-r>8&&b-g>3)cool++;
        }}
        if(!(n>0&&100L*dark>=5L*n&&100L*dark<=30L*n&&100L*deep<6L*n&&100L*bright>=17L*n&&100L*bright<=48L*n
           &&100L*muted>=50L*n&&100L*muted<=94L*n&&100L*blue>=25L*n&&100L*blue<=65L*n&&100L*cyan>=10L*n&&100L*cyan<=45L*n
           &&100L*gold<8L*n&&100L*red<8L*n&&100L*green<8L*n&&100L*cool>=12L*n))return false;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);if(l<=45||l>=240)continue;
            int gap=0;for(int j=0;j<4;j++){int v=src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];gap=Math.max(gap,Math.max(Math.abs(r-(v>>16&255)),Math.max(Math.abs(g-(v>>8&255)),Math.abs(b-(v&255)))));}
            if(gap<10)flat++;
        }}
        return 100L*flat>=25L*n;
    }
    /** Continuous calibrated blue/red/white ray for cool dusk material.
     * Restrict opposing warm pigments while retaining the shadow shoulder. */
    static float snowDuskMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-5)/25f)*ramp((b-g+3)/22f)*ramp((y-16)/28f)*ramp((250-y)/35f);
    }
    static int snowDuskTarget(int t,int c,int[][]pal,float m){
        float y=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        float h=Math.max(-.6f,Math.min(2.5f,(r-g)/Math.max(1,b-g)));
        float red=Math.max(0,Math.min(.40f,(24+40*h)/(136+40*h))),blue=1-red,ly=86f+2f*red;
        float wh=Math.max(0,Math.min(1,(y-ly)/138f)),bk=Math.max(0,Math.min(1,(ly-y)/38f));
        float f=m;int z=0;for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=wh*pal[1][k]+bk*pal[0][k]+(1-wh-bk)*(red*pal[3][k]+blue*pal[4][k]);z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));}
        return z|0xff000000;
    }
    static int protectSnowDusk(int ink,int c,float[]rgb,int[][]pal,float m,float violet,float penalty){
        if(m<=0&&violet<=0)return ink;int y=Quality.luma(c);float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?penalty*Math.max(m,violet):k==5?penalty*.7f*Math.max(m,violet):k==0?penalty*.3f*m*ramp((y-90)/60f):k==1?penalty*.45f*m*ramp((115-y)/45f):0);if(d<best){best=d;p=k;}}
        return p;
    }
    /** Dark cool and near-neutral textile shading: strongly suppress
     * conspicuous yellow/green/white excursions above the paper floor. */
    static float darkDuskCoatMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float nearNeutral=ramp((22-Cartoon.spread(r,g,b))/18f);
        float cool=ramp((b-r+7)/17f)*ramp((g-r+8)/17f);
        return Math.max(nearNeutral,cool)*ramp((90-y)/35f);
    }
    static int protectDarkDuskCoat(int ink,int c,float[]rgb,int[][]pal,float m){
        if(m<=0||(ink!=2&&ink!=5&&ink!=1))return ink;int y=Quality.luma(c);float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?250000*m:k==5?250000*.4f*m:k==1?250000*.5f*m:k==3?250000*.05f*m:0);if(d<best){best=d;p=k;}}
        return p;
    }
    static byte[] snowDuskRaster(int[]pixels,Panel ideal,int w,int h){
        byte[] raw=new byte[pixels.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
        for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0,t=ideal.mapped(target(c));
                float m=snowDuskMask(c)*1f,warm=lanternWarmMask(c),violet=duskVioletMask(c);
                if(m>0)t=snowDuskTarget(t,c,palette,m);if(violet>0)t=duskVioletTarget(t,c,palette,violet*.55f);
                if(warm>0)t=lanternWarmTarget(t,c,palette,warm);
                float glint=warmGlintMask(c);if(glint>0)t=warmGlintTarget(t,c,palette,glint);if(glint>warm)warm=glint;
                for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));key=(key<<6)|((int)rgb[k]>>2);}
                int ink=IdealTone.protectWhite(protectSnowDusk(ideal.choose(key),c,rgb,palette,m,violet,60000f),yy,rgb,palette,16);
                float dark=darkDuskCoatMask(c);ink=IdealTone.protectWhite(protectDarkDuskCoat(ink,c,rgb,palette,dark),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=Math.max(0.65f*Math.max(m,violet),0.6f*dark)*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;}
                if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;}
            }
            float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
    /** Blue-dominant low-key scenes with a moderate muted component.
     * Exclude nearly black, high-key, warm and cyan-dominant artwork. */
    static boolean acceptsSnowDusk(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,blue=0,cyan=0,gold=0,red=0,green=0,neutral=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);n++;
            if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(span<38)muted++;if(span<12)neutral++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
        }}
        return n>0&&100L*dark>=8L*n&&100L*dark<=32L*n&&200L*deep>=n&&100L*deep<=20L*n&&100L*bright>=2L*n&&100L*bright<=20L*n
          &&100L*muted>=25L*n&&100L*muted<=60L*n&&100L*blue>=63L*n&&100L*cyan>=16L*n&&100L*cyan<=45L*n
          &&100L*neutral<8L*n&&100L*gold<5L*n&&100L*red<5L*n&&100L*green<5L*n;
    }
    /** Muted mixed red/cool lighting with shallow shadows and a small
     * highlight component. Retain the existing red spectral mapping and
     * preserve snow, reflections and genuine white glints. */
    static boolean acceptsMixedSnow(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,blue=0,cyan=0,gold=0,red=0,green=0,neutral=0,cool=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);n++;
            if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(span<38)muted++;if(span<12)neutral++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
            if(l<100&&b-r>8&&b-g>3)cool++;
        }}
        return n>0&&100L*dark>=10L*n&&100L*dark<=48L*n&&100L*deep<10L*n&&200L*bright>=n&&100L*bright<=18L*n
          &&100L*muted>=45L*n&&100L*muted<=93L*n&&100L*neutral>=5L*n&&100L*neutral<=45L*n&&100L*blue>=2L*n&&100L*blue<=32L*n&&100L*cyan>=n&&100L*cyan<=35L*n
          &&100L*cool>=10L*n&&100L*red>=8L*n&&100L*red<=45L*n&&100L*gold<10L*n&&100L*green<6L*n;
    }
    static float mixedSnowBlueMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-2)/18f)*ramp((b-g+3)/13f)*ramp((y-33)/22f)*ramp((200-y)/50f);
    }
    static int mixedSnowBlueTarget(int t,int c,int[][]pal,float m){
        float r=c>>16&255,g=c>>8&255,y=Quality.luma(c);
        // Luminance shoulder and a muted, paper-blue opponent ray.
        float red=Math.max(0,Math.min(.30f,(r-g+8)/45f)),blue=1-red,ly=86+2*red;
        float wh=Math.max(0,Math.min(.7f,(y-ly)/138f)),bk=Math.max(0,Math.min(1,(ly-y)/38f));
        float f=m;int z=0;for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=wh*pal[1][k]+bk*pal[0][k]+(1-wh-bk)*(red*pal[3][k]+blue*pal[4][k]);z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));}
        return z|0xff000000;
    }
    static int mixedSnowProtect(int ink,int c,float[]rgb,int[][]pal,float m,float penalty){
        if(m<=0)return ink;int y=Quality.luma(c);float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?penalty*m:k==5?.8f*penalty*m:k==1?.45f*penalty*m*ramp((105-y)/45f):k==3?.25f*penalty*m:0);if(d<best){best=d;p=k;}}
        return p;
    }
    static byte[] mixedSnowRaster(int[]pixels,Panel ideal,int w,int h){
        byte[] raw=new byte[pixels.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
        // Exact source-only lookup: target and masks are independent of
        // residual history and local gradients.
        final int cacheSize=16384,stride=5;
        int[] cacheKeys=new int[cacheSize],cacheTargets=new int[cacheSize];
        boolean[] cacheValid=new boolean[cacheSize];float[] cacheMasks=new float[cacheSize*stride];
        for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0,t;
                int hash=c*0x9e3779b9;hash^=hash>>>16;int slot=hash&(cacheSize-1),a=slot*stride;
                float m,dark,lift,first,blend;
                if(cacheValid[slot]&&cacheKeys[slot]==c){
                    t=cacheTargets[slot];m=cacheMasks[a];dark=cacheMasks[a+1];lift=cacheMasks[a+2];first=cacheMasks[a+3];blend=cacheMasks[a+4];
                }else{
                    t=ideal.mapped(target(c));m=mixedSnowBlueMask(c)*0.75f;
                    if(m>0)t=mixedSnowBlueTarget(t,c,palette,m);
                    dark=darkDuskCoatMask(c)*ramp(((c&255)-(c>>16&255)+5)/15f);
                    lift=2f*ramp((yy-8)/22f)*ramp((100-yy)/35f)*(1-m);
                    first=1-.22f*ramp((95-yy)/50f)*(1-m);
                    blend=Math.max(0.45f*m,0.35f*dark);
                    cacheKeys[slot]=c;cacheTargets[slot]=t;cacheValid[slot]=true;cacheMasks[a]=m;cacheMasks[a+1]=dark;cacheMasks[a+2]=lift;cacheMasks[a+3]=first;cacheMasks[a+4]=blend;
                }
                for(int k=0;k<3;k++)rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                rgb[0]=Math.max(0,Math.min(255,rgb[0]+lift));key=((int)rgb[0]>>2)<<12|((int)rgb[1]>>2)<<6|((int)rgb[2]>>2);
                int ink=IdealTone.protectWhite(mixedSnowProtect(ideal.choose(key),c,rgb,palette,m,55000f),yy,rgb,palette,16);
                ink=IdealTone.protectWhite(protectDarkDuskCoat(ink,c,rgb,palette,dark),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                // Compact transport only where the source is locally smooth.
                float f=blend*ramp((40-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?first:1);}
                if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?first:1);}
            }
            float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
    /** Smooth mixed warm daylight and cool reflected material. Use
     * independent source-color statistics rather than image identity. */
    static boolean acceptsRainLight(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,blue=0,cyan=0,gold=0,red=0,green=0,neutral=0,skin=0,flat=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);n++;
            if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(span<38)muted++;if(span<12)neutral++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
            if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
        }}
        if(!(n>0&&100L*dark>=2L*n&&100L*dark<=25L*n&&100L*deep<3L*n&&100L*bright>=8L*n&&100L*bright<=36L*n
          &&100L*muted>=40L*n&&100L*muted<=78L*n&&100L*neutral>=7L*n&&100L*neutral<=28L*n&&100L*blue>=2L*n&&100L*blue<=18L*n&&100L*cyan>=8L*n&&100L*cyan<=40L*n
          &&100L*skin>=10L*n&&100L*skin<=35L*n&&100L*red>=2L*n&&100L*red<=29L*n&&100L*gold>=12L*n&&100L*gold<=35L*n&&100L*green<12L*n))return false;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
            if(l>45&&l<240){int gap=0;for(int j=0;j<4;j++){int v=src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];gap=Math.max(gap,Math.max(Math.abs(r-(v>>16&255)),Math.max(Math.abs(g-(v>>8&255)),Math.abs(b-(v&255)))));}if(gap<10)flat++;}
        }}
        return 100L*flat>=25L*n;
    }
    static float rainBlueMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-4)/22f)*ramp((b-g+13)/24f)*ramp((y-32)/25f)*ramp((220-y)/45f);
    }
    static float rainRoseMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g-10)/35f)*ramp((b-g+12)/26f)*ramp((r-b+8)/40f)*ramp((y-115)/60f)*ramp((255-y)/25f);
    }
    static int rainBlueTarget(int t,int c,int[][]pal,float m,float maxGreen,float lift){
        float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c)+lift*m;
        float green=Math.max(0,Math.min(maxGreen,(40-(b-g))/64f)),blue=1-green,ly=86+10*green;
        float wh=Math.max(0,Math.min(.8f,(y-ly)/(224-ly))),bk=Math.max(0,Math.min(1,(ly-y)/(ly-48)));
        int z=0;for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=wh*pal[1][k]+bk*pal[0][k]+(1-wh-bk)*(green*pal[5][k]+blue*pal[4][k]);z=(z<<8)|Render.clip(Math.round(u+(p-u)*m));}
        return z|0xff000000;
    }
    static int rainRoseTarget(int t,int c,int[][]pal,float m){
        float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);float wh=Math.max(0,Math.min(1,(y-88)/136f));
        float blue=Math.max(0,Math.min(.15f,(b-g)/50f));int z=0;for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=wh*pal[1][k]+(1-wh)*((1-blue)*pal[3][k]+blue*pal[4][k]);z=(z<<8)|Render.clip(Math.round(u+(p-u)*m));}return z|0xff000000;
    }
    static int protectRain(int ink,int c,float[]rgb,int[][]pal,float m,float rose,float penalty){
        if(m<=0&&rose<=0)return ink;int y=Quality.luma(c);float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?penalty*m+.6f*penalty*rose:k==5?.28f*penalty*m+.75f*penalty*rose:k==1?.4f*penalty*m*ramp((100-y)/40f):k==0?.4f*penalty*m*ramp((y-87)/45f)+.6f*penalty*rose:k==3?.4f*penalty*m:k==4?.4f*penalty*rose:0);if(d<best){best=d;p=k;}}return p;
    }
    static float rainWarmMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g+5)/23f)*ramp((g-b+6)/23f)*ramp((y-90)/40f)*ramp((235-y)/45f);
    }
    static int rainWarmTarget(int t,int c,int[][]pal,float m,float lift){
        float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c)+lift*m;
        float ye=Math.max(0,Math.min(.6f,(g-b)/128f)),red=Math.max(0,Math.min(.65f,(r-g-32*ye)/112f));
        float remain=Math.max(0,1-red-ye),wh=Math.max(0,Math.min(remain,(y-48-143*ye-40*red)/176f)),bk=remain-wh;
        int z=0;for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=wh*pal[1][k]+bk*pal[0][k]+red*pal[3][k]+ye*pal[2][k];z=(z<<8)|Render.clip(Math.round(u+(p-u)*m));}
        return z|0xff000000;
    }
    static byte[] rainLightRaster(int[]pixels,Panel ideal,int w,int h){
        byte[] raw=new byte[pixels.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
        for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0,t=ideal.mapped(target(c));
                float m=rainBlueMask(c)*1f,rose=rainRoseMask(c)*0.25f,warm=rainWarmMask(c)*0.4f;
                if(m>0)t=rainBlueTarget(t,c,palette,m,0.35f,2f-24f*ramp((yy-100)/40f));if(rose>0)t=rainRoseTarget(t,c,palette,rose);if(warm>0)t=rainWarmTarget(t,c,palette,warm,6f);
                for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));key=(key<<6)|((int)rgb[k]>>2);}
                int ink=IdealTone.protectWhite(protectRain(ideal.choose(key),c,rgb,palette,m,rose,55000f),yy,rgb,palette,16);
                float dark=darkDuskCoatMask(c)*0.55f;ink=IdealTone.protectWhite(protectDarkDuskCoat(ink,c,rgb,palette,dark),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=Math.max(0.85f*Math.max(m,rose),0.3f*dark)*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;}
                if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;}
            }
            float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
    /** Mixed cool dim illumination with substantial cyan and neutral
     * material. Exclude highly saturated, monochrome, bright and deeply
     * dark scenes. The rainfall pattern is never inferred from identity. */
    static boolean acceptsStormMix(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,neutral=0,muted=0,blue=0,cyan=0,coolDark=0,gold=0,red=0,green=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);n++;
            if(l<65)dark++;if(l>185)bright++;if(span<12)neutral++;if(span<38)muted++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(l<100&&b-r>8&&b-g>3)coolDark++;
            if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
        }}
        return n>0&&100L*dark>=10L*n&&100L*dark<=36L*n&&100L*bright>=3L*n&&100L*bright<16L*n
             &&100L*muted>=35L*n&&100L*muted<=75L*n&&100L*neutral>=4L*n&&100L*blue>=28L*n&&100L*cyan>=30L*n
             &&100L*coolDark>=12L*n&&100L*gold<9L*n&&100L*red<13L*n&&100L*green<8L*n;
    }
    static float stormSageMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c),span=Cartoon.spread(r,g,b);
        return ramp((28-span)/18f)*ramp((g-r+8)/14f)*ramp((g-b+4)/10f)*ramp((y-70)/35f)*ramp((225-y)/35f);
    }
    // A restrained green/yellow component retains genuine cool skin or
    // sage fabric tint, instead of replacing it with a bright olive cast.
    static int stormSageTarget(int t,int c,int[][]pal,float sage){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float gr=Math.max(0,Math.min(.18f,(g-r)/48f))*.5f,ye=Math.max(0,Math.min(.13f,(g-b-40*gr)/128f))*.5f;
        float amount=Math.max(0,Math.min(1-gr-ye,(y-48-52*gr-143*ye)/176f)),strength=.8f*sage;int z=0;
        for(int k=0;k<3;k++){
            float u=t>>(16-8*k)&255,pig=pal[0][k]*(1-amount-gr-ye)+amount*pal[1][k]+gr*pal[5][k]+ye*pal[2][k];
            z=(z<<8)|Render.clip(Math.round(u+(pig-u)*strength));
        }
        return z|0xff000000;
    }
    static int protectStormSage(int ink,float[]rgb,int[][]pal,float sage){
        if(sage<=0||(ink!=2&&ink!=5&&ink!=3&&ink!=4))return ink;
        float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){
            float dist=IdealWarmToneInk.distance(rgb,pal[k])+(k==5?8000f*sage:k==2?4800f*sage:k==3||k==4?2000f*sage:0);
            if(dist<best){best=dist;p=k;}
        }
        return p;
    }
    static byte[] stormRaster(int[]pixels,Panel ideal,int w,int h,boolean shadow){
        byte[] raw=new byte[pixels.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
        for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0,t=ideal.mapped(target(c));
                float sh=shadow?ramp((95-yy)/50f):0;float lift=shadow?12f*ramp((yy-8)/22f)*ramp((100-yy)/35f):0;
                float m=rainBlueMask(c)*0.6f,rose=rainRoseMask(c)*0.25f,warm=rainWarmMask(c)*0.4f;
                if(m>0)t=rainBlueTarget(t,c,palette,m,0.35f,0f);if(rose>0)t=rainRoseTarget(t,c,palette,rose);if(warm>0)t=rainWarmTarget(t,c,palette,warm,6f);
                float neutral=IdealNeutralPigment.mask(c)*0.5f;
                float sage=stormSageMask(c);
                if(sage>0)t=stormSageTarget(t,c,palette,sage);

                if(neutral>0)t=IdealNeutralPigment.target(t,c,palette,neutral);
                for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]+(k==0?lift:0)));key=(key<<6)|((int)rgb[k]>>2);}
                int ink=IdealTone.protectWhite(protectRain(ideal.choose(key),c,rgb,palette,m,rose,55000f),yy,rgb,palette,16);
                ink=IdealNeutralPigment.choose(ink,c,rgb,palette,neutral);
                if(sage>0)ink=protectStormSage(ink,rgb,palette,sage);

                float dark=darkDuskCoatMask(c)*0.55f;ink=IdealTone.protectWhite(protectDarkDuskCoat(ink,c,rgb,palette,dark),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=Math.max(0.85f*Math.max(Math.max(m,rose),.45f*neutral),0.3f*dark)*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1-.22f*sh:1);}
                if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1-.22f*sh:1);}
            }
            float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
    // Broad neutral shadow surfaces beneath warm, mixed illumination.
    static boolean acceptsStoneShade(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,blue=0,red=0,green=0,shade=0,flat=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);n++;
            if(l<65)dark++;if(l>185)bright++;if(span<38)muted++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
            if(l>58&&l<138&&span<32){shade++;int gap=0;for(int j=0;j<4;j++)gap=Math.max(gap,Cartoon.distance(c,src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)]));if(gap<12)flat++;}
        }}
        return n>0&&100L*dark<24L*n&&100L*bright>=2L*n&&100L*bright<35L*n&&100L*muted>=50L*n&&100L*muted<85L*n
            &&100L*blue<8L*n&&100L*red>=12L*n&&100L*green<5L*n&&100L*shade>=22L*n&&100L*flat>=16L*n;
    }
    static float stoneMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c),span=Cartoon.spread(r,g,b);
        return ramp((y-48)/17f)*ramp((190-y)/85f)*ramp((50-span)/32f);
    }
    // Solve in the nominal paper RGB simplex; diffuse the resulting ink fractions,
    // not a hard-switching spectral target. Yellow is not needed for neutral shadows.
    static void stoneWeights(int c,float[]weights,float lift){
        float r=(c>>16&255)-48+lift,g=(c>>8&255)-48+lift,b=(c&255)-48+lift;
        float rw=.008125f*r-.00175f*g-.00075f*b,bw=-.00125f*r-.0055f*g+.0155f*b,gw=-.00125f*r+.0195f*g-.0095f*b;
        float wh=Math.max(0,Math.min(.85f,(rw+bw+gw-1)/3.07f));
        r-=176*wh;g-=176*wh;b-=176*wh;
        rw=Math.max(0,.008125f*r-.00175f*g-.00075f*b);
        bw=Math.max(0,-.00125f*r-.0055f*g+.0155f*b);
        gw=Math.max(0,-.00125f*r+.0195f*g-.0095f*b);
        float total=rw+bw+gw,scale=total>1-wh?(1-wh)/total:1;
        rw*=scale;bw*=scale;gw*=scale;
        float bk=Math.max(0,1-wh-rw-bw-gw),y=Quality.luma(c);
        // In muted mid-shadows a small compound mixture is less
        // conspicuous than a black/white pair. Keep the true shadow floor.
        float blackTrim=bk*.9f*ramp((y-65)/25f)*ramp((124-y)/28f);
        float whiteTrim=wh*.98f*ramp((125-y)/35f);
        float chroma=rw+bw+gw;
        if(chroma>.01f){float scale2=(chroma+blackTrim+whiteTrim)/chroma;rw*=scale2;bw*=scale2;gw*=scale2;bk-=blackTrim;wh-=whiteTrim;}
        weights[0]=bk;weights[1]=wh;weights[2]=0;weights[3]=rw;weights[4]=bw;weights[5]=gw;
    }
    static byte[] stoneRaster(int[]pixels,Panel ideal,int w,int h,boolean warm){
        int[] base=pixels.clone();byte[] raw;
        if(warm)raw=IdealWarmToneInk.rasterBase(base,ideal,0);else{for(int y=0;y<h;y++){FrameTools.checkpoint(y);for(int x=0,i=y*w;x<w;x++,i++)base[i]=target(base[i]);}raw=ideal.raster(base,100,0);}
        float[]row=new float[(w+2)*6],next=new float[row.length],weights=new float[6],acc=new float[6];
        int[]fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
        for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*6,c=pixels[i];float m=ramp((stoneMask(c)-.05f)/.75f);
                int yy=Quality.luma(c);
                if(m<=0&&!(yy<64&&Vision.ink(raw,i)==1))continue;
                if(yy<64&&Vision.ink(raw,i)==1)m=1;
                stoneWeights(c,weights,0);
                int baseline=Vision.ink(raw,i),ink=0;float best=-Float.MAX_VALUE;
                for(int k=0;k<6;k++){float target=m*weights[k]+(baseline==k?1-m:0);acc[k]=target+row[q+k];if((k!=1||yy>=64)&&acc[k]>best){best=acc[k];ink=k;}}
                int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(pixels[i-w],pixels[i+w]));
                float f=.85f*m*ramp((35-gap)/30f);
                for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=(1-f)*fs[j+2]/16f;float[]dst=dy==0?row:next;for(int k=0;k<6;k++)dst[q+6*dx+k]+=(acc[k]-(k==ink?1:0))*scale;}
                if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=f*compact[j+2]/4f;float[]dst=dy==0?row:next;for(int k=0;k<6;k++)dst[q+6*dx+k]+=(acc[k]-(k==ink?1:0))*scale;}
                int shift=(i&1)==0?4:0;raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[ink]<<shift));
            }
            float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];return raw;
    }
    // Predominantly bright cyan outdoor scenes without a large dark floor.
    // Correct the sky in the Ideal paper space; keep the true green foliage separate.
    static boolean acceptsClearCyan(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,blue=0,cyan=0,red=0,green=0,flat=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<80&&l>35)cyan++;
            if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
            if(l>85&&l<245){int gap=0;for(int j=0;j<4;j++)gap=Math.max(gap,Cartoon.distance(c,src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)]));if(gap<12)flat++;}
        }}
        return n>0&&100L*dark<5L*n&&100L*bright>=2L*n&&100L*bright<=65L*n&&100L*muted<25L*n
          &&100L*blue>=60L*n&&100L*cyan>=65L*n&&100L*red<5L*n&&100L*green<25L*n&&100L*flat>=35L*n;
    }
    static float clearCyanMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-r-7)/24f)*ramp((b-r-12)/35f)*ramp((b-g+5)/20f)*ramp((y-65)/35f)*ramp((250-y)/30f);
    }
    static int clearCyanTarget(int t,int c,int[][]pal,float m,float greenMax,float lift){
        float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c)+lift*m;
        float green=Math.max(0,Math.min(greenMax,(32-(b-g))/80f)),blue=1-green,ly=86+10*green;
        float wh=Math.max(0,Math.min(1,(y-ly)/(224-ly))),bk=Math.max(0,Math.min(1,(ly-y)/(ly-48)));
        int z=0;for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=wh*pal[1][k]+bk*pal[0][k]+(1-wh-bk)*(green*pal[5][k]+blue*pal[4][k]);z=(z<<8)|Render.clip(Math.round(u+(p-u)*m));}return z|0xff000000;
    }
    static int protectClearCyan(int ink,int c,float[]rgb,int[][]pal,float m,float pen){
        if(m<=0)return ink;
        int y=Quality.luma(c),g=c>>8&255,b=c&255;float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?pen*m:k==3?pen*m*.8f:k==5?pen*m*.75f*ramp((b-g+4)/25f):k==0?pen*m*.5f*ramp((y-80)/70f):0);if(d<best){best=d;p=k;}}return p;
    }
    static float clearGreenMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-r-5)/20f)*ramp((g-b-12)/28f)*ramp((y-80)/45f)*ramp((250-y)/35f);
    }
    static int clearGreenTarget(int t,int c,int[][]pal,float m,float lift,float lightMix){
        float r=c>>16&255,g=c>>8&255,b=c&255;
        float green=Math.max(0,Math.min(1,(224-r-lift)/160f));
        float yellow=Math.max(0,Math.min(1-green,(72*green+224*(1-green)-b-lift)/160f));
        float white=1-green-yellow;int z=0;
        for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=green*pal[5][k]+yellow*pal[2][k]+white*pal[1][k];z=(z<<8)|Render.clip(Math.round(u+(p-u)*m*(k==0?lightMix:1)));}return z|0xff000000;
    }
    static int protectClearGrass(int ink,int c,float[]rgb,int[][]pal,float m,float pen){
        if(m<=0)return ink;
        float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==3||k==4?pen*m:k==0?pen*m*.4f:0);if(d<best){best=d;p=k;}}return p;
    }
    // Preserve genuine narrow bright clouds and luminous details rather
    // than lifting flat sky indiscriminately.
    static float clearHighlightMask(int[]pixels,int w,int h,int x,int y,int radius,int c,int yy){
        if(yy<=150||x<radius||x>=w-radius||y<radius||y>=h-radius)return 0;
        int i=y*w+x;
        float around=(Quality.luma(pixels[i-radius])+Quality.luma(pixels[i+radius])+Quality.luma(pixels[i-radius*w])+Quality.luma(pixels[i+radius*w]))*.25f;
        return ramp((yy-around-5)/22f)*ramp((yy-150)/55f)*ramp((48-Cartoon.spread(c>>16&255,c>>8&255,c&255))/28f);
    }
    static byte[] clearCyanRaster(int[]pixels,Panel ideal,int w,int h){
        byte[] raw=new byte[pixels.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][]palette=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[]fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};float guard=4f,compactStrength=1.2f;
        float strength=.4f,greenMax=.2f,lift=-8f,pen=12000f,grassStrength=.6f,grassLift=8f,grassLight=0;float boost=12f;int radius=Math.max(2,Math.round(w*12/1200f));
        for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
          for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
            int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0,t=ideal.mapped(target(c));float m=clearCyanMask(c)*strength;
            if(m>0)t=clearCyanTarget(t,c,palette,m,greenMax,lift);float grass=clearGreenMask(c)*grassStrength;if(grass>0)t=clearGreenTarget(t,c,palette,grass,grassLift,grassLight);
            float beam=clearHighlightMask(pixels,w,h,x,y,radius,c,yy);
            if(beam>0)t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+boost*beam)),t>>8&255,t&255);
            for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));key=(key<<6)|((int)rgb[k]>>2);}
            int ink=IdealTone.protectWhite(protectClearGrass(protectClearCyan(ideal.choose(key),c,rgb,palette,m,pen),c,rgb,palette,grass,18000f),yy,rgb,palette,16);
            int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(pixels[i-w],pixels[i+w]));
            ink=IdealHighKeySilk.streakGuard(ink,raw,x,y,dir,w,Math.min(1,guard*m*ramp((18-gap)/15f)),rgb,palette);
            raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
            float f=compactStrength*Math.max(m,.6f*grass)*ramp((35-gap)/30f);
            for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;}
            if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;}
          }
          float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];return raw;
    }
    /** Smooth blue/cyan mid-key light with subdued mixed colors. Existing
     * night, warm, green and specialized sky transports remain separate. */
    static boolean acceptsEveningBlue(int[] src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,blue=0,cyan=0,green=0,gold=0,flat=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(g-r>8&&g-b>12&&l>40)green++;if(r-g>7&&g-b>17&&l>100)gold++;
        }}
        if(!(n>0&&100L*dark<=40L*n&&100L*bright>=8L*n&&100L*bright<=60L*n
            &&100L*muted>=25L*n&&100L*muted<=80L*n&&100L*blue>=40L*n&&100L*cyan>=25L*n
            &&100L*green<8L*n&&100L*gold<7L*n))return false;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int i=y*w+x,c=src[i],l=Quality.luma(c);if(l<=45||l>=240)continue;
            int gap=0;for(int j=0;j<4;j++)gap=Math.max(gap,Cartoon.distance(c,src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)]));
            if(gap<10)flat++;
        }}
        return 100L*flat>=40L*n;
    }
    // Preserve the yellow-white axis for genuinely warm near-white glints.
    static int eveningGlintTarget(int target,int c,int[][]pal,float mask){
        float ye=Math.max(0,Math.min(.90f,(224-(c&255))/160f));int z=0;
        for(int k=0;k<3;k++){
            float old=target>>(16-8*k)&255,desired=ye*pal[2][k]+(1-ye)*pal[1][k];
            z=(z<<8)|Render.clip(Math.round(old+(desired-old)*mask));
        }
        return z|0xff000000;
    }
    /** Source palette family: mixed warm illumination and cool shadow material. */
    static boolean acceptsMixedLampPortrait(int[] src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,blue=0,cyan=0,skin=0,blush=0,gold=0,red=0,green=0,coolDark=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            if(r-g>14&&r-g<65&&g-b>-12&&g-b<25&&l>90&&l<236)blush++;
            if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
            if(l<100&&b-r>8&&b-g>3)coolDark++;
        }}
        return n>0&&100L*dark>=10L*n&&100L*dark<=30L*n&&100L*bright>=3L*n&&100L*bright<=22L*n
            &&100L*blue>=24L*n&&100L*blue<=48L*n&&100L*cyan>=13L*n&&100L*cyan<=40L*n
            &&100L*skin>=5L*n&&100L*blush>=13L*n&&100L*red>=15L*n&&100L*red<=42L*n
            &&100L*gold<12L*n&&100L*green<4L*n&&100L*coolDark>=12L*n&&100L*muted>=30L*n;
    }
    /** Low-key muted cool material, independent of subject or filename. */
    static boolean acceptsDimCoolMaterial(int[] src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,cyan=0,coolDark=0,gold=0,red=0,green=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(l<100&&b-r>8&&b-g>3)coolDark++;
            if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
        }}
        return n>0&&100L*dark>=30L*n&&100L*dark<=75L*n&&100L*bright<12L*n&&100L*muted>=70L*n
            &&100L*cyan>=15L*n&&100L*coolDark>=25L*n&&100L*gold<5L*n&&100L*red<6L*n&&100L*green<6L*n;
    }
    /** Mid/high-key mixed warm and cool illumination, with distinct red,
     * gold and green material. Reject dominant cyan and low-texture fills. */
    static boolean acceptsMixedHighlight(int[] src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,red=0,gold=0,green=0,cyan=0,blue=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
            if(g-r>8&&g-b>12&&l>40)green++;
            if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(b-r>20&&b-g>12&&l>35)blue++;
        }}
        if(n==0||100L*dark<5L*n||100L*dark>35L*n||100L*bright<12L*n||100L*bright>55L*n
          ||100L*muted<25L*n||100L*muted>80L*n||100L*red<18L*n||100L*gold<5L*n||100L*gold>25L*n
          ||100L*green<5L*n||100L*green>25L*n||100L*cyan<3L*n||cyan>=red||100L*blue>30L*n)return false;
        int texture=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int i=y*w+x,c=src[i],l=Quality.luma(c);if(l<=25||l>=240)continue;
            int gap=0;for(int j=0;j<4;j++)gap=Math.max(gap,Cartoon.distance(c,src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)]));
            if(gap>25)texture++;
        }}
        return 100L*texture>=25L*n;
    }
    /** Deep, predominantly blue scenes with a small luminous shoulder.
     * Keep fully dark, pure cyan, warm-lit and high-key material on the
     * existing routes; the selection uses only prepared source colours. */
    static boolean acceptsBlueNightLights(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,cyan=0,blue=0,green=0,red=0,gold=0,coolDark=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(b-r>20&&b-g>12&&l>35)blue++;
            if(g-r>8&&g-b>12&&l>40)green++;
            if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
            if(l<100&&b-r>8&&b-g>3)coolDark++;
        }}
        return n>0&&100L*dark>=40L*n&&100L*dark<=70L*n&&100L*deep<=30L*n
          &&100L*bright>=n&&100L*bright<=10L*n&&100L*muted>=18L*n&&100L*muted<=50L*n
          &&100L*cyan>=20L*n&&cyan<=blue&&100L*blue>=40L*n&&100L*green<=10L*n
          &&100L*red<=5L*n&&100L*gold<=5L*n&&100L*coolDark>=50L*n;
    }
    /** High-key red and green materials with rose shading and textured cool accents.
     * Select from prepared source colours, not subject identity. */
    static boolean acceptsFestiveRedGreen(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,red=0,gold=0,green=0,blue=0,rose=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
            if(g-r>8&&g-b>12&&l>40)green++;if(b-r>20&&b-g>12&&l>35)blue++;
            if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
        }}
        if(n==0||100L*dark>8L*n||100L*bright<30L*n||100L*bright>65L*n
          ||100L*muted<25L*n||100L*muted>70L*n||100L*red<25L*n||100L*red>48L*n
          ||100L*gold<3L*n||100L*gold>20L*n||100L*green<4L*n||100L*green>25L*n
          ||100L*blue>18L*n||100L*rose<8L*n)return false;
        int texture=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int i=y*w+x,c=src[i],l=Quality.luma(c);if(l<=25||l>=240)continue;
            int gap=0;for(int j=0;j<4;j++)gap=Math.max(gap,Cartoon.distance(c,src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)]));
            if(gap>25)texture++;
        }}
        return 100L*texture>=25L*n&&100L*texture<=60L*n;
    }
    /** Very low-key blue/cyan material with a small warm-light component.
     * Cool-dominant shadows need headroom for blue tonal separation;
     * neutral-dominant interiors need a gentler lift and stronger white guard. */
    static int lowKeyWarmRoute(int[]src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,blue=0,cyan=0,coolDark=0,red=0,gold=0,green=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
            if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
            if(l<100&&b-r>8&&b-g>3)coolDark++;
            if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
            if(g-r>8&&g-b>12&&l>40)green++;
        }}
        if(n==0||100L*dark<60L*n||100L*dark>82L*n||100L*deep<25L*n||100L*deep>50L*n||100L*bright>7L*n
           ||100L*muted<20L*n||100L*muted>75L*n||100L*blue<30L*n||100L*blue>70L*n
           ||100L*cyan<15L*n||100L*cyan>60L*n||100L*coolDark<45L*n||100L*red<n||100L*red>10L*n
           ||100L*gold>8L*n||100L*green>5L*n)return 0;
        int texture=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int i=y*w+x,c=src[i],l=Quality.luma(c);if(l<=25||l>=240)continue;
            int gap=0;for(int j=0;j<4;j++)gap=Math.max(gap,Cartoon.distance(c,src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)]));
            if(gap>25)texture++;
        }}
        if(100L*texture<10L*n)return 0;
        if(100L*coolDark>=65L*n)return 1;
        if(100L*coolDark<60L*n&&100L*muted>=55L*n)return 2;
        return 0;
    }
    /** Shared local spectral ray and damped chroma transport. */

    static byte[] mixedDimRaster(int[]pixels,Panel ideal,int w,int h){return mixedDimRaster(pixels,ideal,w,h,false,false,false,0);}
    static byte[] mixedHighlightRaster(int[]pixels,Panel ideal){int w=FrameTools.width(pixels);return mixedDimRaster(pixels,ideal,w,pixels.length/w,true,false,false,0);}
    static byte[] blueNightLightsRaster(int[]pixels,Panel ideal){int w=FrameTools.width(pixels);return mixedDimRaster(pixels,ideal,w,pixels.length/w,false,true,false,0);}
    static byte[] festiveRedGreenRaster(int[]pixels,Panel ideal){int w=FrameTools.width(pixels);return mixedDimRaster(pixels,ideal,w,pixels.length/w,false,false,true,0);}
    static byte[] lowKeyWarmRaster(int[]pixels,Panel ideal,int route){int w=FrameTools.width(pixels);return mixedDimRaster(pixels,ideal,w,pixels.length/w,false,true,false,route);}
    private static byte[] mixedDimRaster(int[]pixels,Panel ideal,int w,int h,boolean mixedHighlight,boolean navyLights,boolean festive,int lowKeyWarm){
        byte[] raw=new byte[pixels.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        float[] pure=navyLights?new float[3]:null;int radius=Math.max(2,Math.round(w*8/1200f));
        int[][] palette=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
        for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0,t=ideal.mapped(target(c));
                float jitter=0;
                if(navyLights){
                    // Deterministic, zero-mean pigment-axis threshold perturbation.
                    // Increase it only in extended flat source areas; preserve real edges.
                    int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(pixels[i-w],pixels[i+w]));
                    int longGap=255;
                    if(x>=radius&&x<w-radius&&y>=radius&&y<h-radius)longGap=Math.max(Math.max(Cartoon.distance(c,pixels[i-radius]),Cartoon.distance(c,pixels[i+radius])),Math.max(Cartoon.distance(c,pixels[i-radius*w]),Cartoon.distance(c,pixels[i+radius*w])));
                    int hash=x*0x9e3779b9+y*0x85ebca6b;hash=(hash^(hash>>>16))*0x7feb352d;hash=(hash^(hash>>>15))*0x846ca68b;hash^=hash>>>16;
                    jitter=(.18f+.15f*ramp((18-longGap)/15f))*((hash&65535)/32767.5f-1)*ramp((23-gap)/20f)*ramp((yy-18)/20f)*ramp((245-yy)/28f);
                }
                float sh=ramp((95-yy)/50f);float lift=(lowKeyWarm==1?30f:navyLights?16f:12f)*ramp((yy-8)/22f)*ramp((100-yy)/35f);
                float m=rainBlueMask(c)*(lowKeyWarm==1?.95f:navyLights?.85f:.75f),rose=rainRoseMask(c)*(festive?.35f:.25f),warm=rainWarmMask(c)*(festive?.3f:.4f);
                if(m>0)t=rainBlueTarget(t,c,palette,m,lowKeyWarm==1?.35f:.1f,0f);if(rose>0)t=rainRoseTarget(t,c,palette,rose);if(festive){
                    float scarlet=IdealBrightMixed.rubyScarletMask(c)*.5f,blush=IdealBrightMixed.rubyBlushMask(c)*.5f;
                    if(scarlet>0||blush>0)t=IdealBrightMixed.rubyTarget(t,c,palette,scarlet,blush);
                    float violet=IdealBrightMixed.festivalVioletMask(c)*.7f;
                    if(violet>0)t=IdealBrightMixed.festivalVioletTarget(t,c,palette,violet);
                }
                if(warm>0)t=rainWarmTarget(t,c,palette,warm,6f);
                float deep=duskBlueMask(c)*ramp((110-yy)/45f)*(lowKeyWarm==1?.85f:navyLights?.8f:.65f);
                if(deep>0)t=duskBlueTarget(t,c,palette,deep,lowKeyWarm==1?22f:10f);
                float neutral=IdealNeutralPigment.mask(c)*(festive?1.4f:mixedHighlight?1.2f:0.5f);
                float sage=stormSageMask(c)*0.3f;
                if(sage>0)t=stormSageTarget(t,c,palette,sage);
                float gr=festive?clearGreenMask(c)*.25f:0;if(gr>0)t=clearGreenTarget(t,c,palette,gr,5,.15f);

                if(neutral>0)t=IdealNeutralPigment.target(t,c,palette,neutral);
                float skin=(mixedHighlight||festive)?IdealWarmToneInk.mask(c)*.8f:0;if(skin>0)t=IdealWarmToneInk.target(t,c,palette,skin);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]+(k==0?lift:0)));
                    if(navyLights){pure[k]=rgb[k];float axis=yy<110?palette[4][k]-palette[0][k]:palette[1][k]-palette[4][k];rgb[k]=Math.max(0,Math.min(255,rgb[k]+jitter*axis));}
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(protectRain(ideal.choose(key),c,rgb,palette,m,rose,65000f),yy,rgb,palette,16);
                ink=IdealNeutralPigment.choose(ink,c,rgb,palette,festive?neutral*4f:mixedHighlight?neutral*1.5f:neutral);
                if(sage>0)ink=protectStormSage(ink,rgb,palette,sage);if(gr>0)ink=protectClearGrass(ink,c,rgb,palette,gr,18000f);

                float dark=darkDuskCoatMask(c)*0.9f;ink=IdealTone.protectWhite(protectDarkDuskCoat(ink,c,rgb,palette,dark),yy,rgb,palette,16);
                float guard=ramp(((c&255)-(c>>16&255)-5)/20f)*ramp((120-yy)/55f);
                if(guard>0&&(ink==2||ink==5||ink==3)){
                    float best=Float.MAX_VALUE;int chosen=ink;
                    for(int k=0;k<6;k++){float cost=IdealWarmToneInk.distance(rgb,palette[k])+guard*(k==2?90000f:k==5?30000f:k==3?30000f*.65f:k==1?25000f*ramp((90-yy)/40f):0);if(cost<best){best=cost;chosen=k;}}
                    ink=IdealTone.protectWhite(chosen,yy,rgb,palette,16);
                }
                if(festive){
                    // Suppress the warm ink outliers in cool shadows while keeping
                    // red, green and gold candidates available in their source hues.
                    float cool=ramp((Math.min(c>>8&255,c&255)-(c>>16&255)+10)/18f)*ramp((120-yy)/28f);
                    if((cool>0&&(ink==2||ink==3||ink==5))||(ink==1&&yy<130&&cool>0)){
                        float best=Float.MAX_VALUE;int chosen=ink;
                        for(int k=0;k<6;k++){float cost=IdealWarmToneInk.distance(rgb,palette[k])+cool*(k==2?100000f:k==3?100000f*.6f:k==5?15000f*ramp(((c&255)-(c>>8&255)+5)/22f):0)+(k==1?200000f*ramp((130-yy)/40f)*Math.max(.5f,cool):0);if(cost<best){best=cost;chosen=k;}}
                        ink=IdealTone.protectWhite(chosen,yy,rgb,palette,16);
                    }
                    ink=IdealWarmToneInk.choose(ink,c,rgb,palette,skin);
                    if(yy>108)ink=IdealNeutralPigment.choose(ink,c,rgb,palette,neutral*4f);
                }else if(mixedHighlight||navyLights){
                    float cool=ramp((Math.min(c>>8&255,c&255)-(c>>16&255)+10)/18f)*ramp((120-yy)/28f);
                    float whiteLimit=lowKeyWarm==1?110f:lowKeyWarm==2?118f:108f;
                    if((cool>0&&(ink==2||ink==3||ink==5))||(ink==1&&yy<whiteLimit)){
                        float best=Float.MAX_VALUE;int chosen=ink;
                        for(int k=0;k<6;k++){
                            float cost;
                            if(lowKeyWarm>0){
                                float penalty=lowKeyWarm==1?250000f:200000f;
                                cost=IdealWarmToneInk.distance(rgb,palette[k])+cool*(k==2?penalty:k==3?penalty*.6f:k==5?(lowKeyWarm==1?15000f:22000f)*ramp(((c&255)-(c>>8&255)+5)/22f):0)+(k==1?(lowKeyWarm==1?100000f:150000f)*ramp((whiteLimit-yy)/32f):0);
                            }else cost=IdealWarmToneInk.distance(rgb,palette[k])+cool*(k==2?(navyLights?65000f:75000f):k==3?(navyLights?39000f:45000f):k==5?(navyLights?22000f:15000f)*ramp(((c&255)-(c>>8&255)+5)/22f):0)+(k==1?(navyLights?50000f:90000f)*ramp((110-yy)/28f):0);
                            if(cost<best){best=cost;chosen=k;}
                        }
                        ink=IdealTone.protectWhite(chosen,yy,rgb,palette,16);
                    }
                    ink=IdealWarmToneInk.choose(ink,c,rgb,palette,skin);
                }
                // The threshold is perturbed, not the accumulated source error.
                if(navyLights)for(int k=0;k<3;k++)rgb[k]=pure[k];
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=festive?Math.min(1,Math.max(.95f,Math.max(0.85f*Math.max(Math.max(Math.max(m,deep),rose),.45f*neutral),Math.max(.8f*dark,.6f*gr)))*ramp((110-Math.max(g1,g2))/105f)):Math.max(0.85f*Math.max(Math.max(Math.max(m,deep),rose),.45f*neutral),0.8f*dark)*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1-0.3f*sh:1-0.1f*dark);}
                if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1-0.3f*sh:1-0.1f*dark);}
            }
            float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
    static byte[] raster(int[] pixels,Panel ideal){
        int w=FrameTools.width(pixels);
        if(IdealHighKeyVivid.accepts(pixels,w,pixels.length/w))return IdealHighKeyVivid.raster(pixels,ideal);
        if(IdealCoolKnit.accepts(pixels,w,pixels.length/w))return IdealCoolKnit.raster(pixels,ideal);
        if(acceptsRainLight(pixels,w,pixels.length/w))return rainLightRaster(pixels,ideal,w,pixels.length/w);
        if(acceptsMixedSnow(pixels,w,pixels.length/w))return mixedSnowRaster(pixels,ideal,w,pixels.length/w);
        if(acceptsSnowDusk(pixels,w,pixels.length/w))return snowDuskRaster(pixels,ideal,w,pixels.length/w);
        if(acceptsCoolLantern(pixels,w,pixels.length/w))return coolLanternRaster(pixels,ideal,w,pixels.length/w,false);
        if(acceptsBlueDusk(pixels,w,pixels.length/w))return coolLanternRaster(pixels,ideal,w,pixels.length/w,true);
        if(acceptsStarryDusk(pixels,w,pixels.length/w))return coolLanternRaster(pixels,ideal,w,pixels.length/w,true,true);
        if(IdealBrightMixed.acceptsSnowCloth(pixels,w,pixels.length/w))return IdealBrightMixed.rasterSnowCloth(pixels,ideal);
        if(acceptsCoolCloth(pixels,w,pixels.length/w))return coolLanternRaster(pixels,ideal,w,pixels.length/w,false);
        if(acceptsClearCyan(pixels,w,pixels.length/w))return clearCyanRaster(pixels,ideal,w,pixels.length/w);
        if(acceptsStoneShade(pixels,w,pixels.length/w))return stoneRaster(pixels,ideal,w,pixels.length/w,false);
        if(acceptsEveningBlue(pixels,w,pixels.length/w))return IdealShadow.raster(pixels,ideal,true,0);
        if(acceptsStormMix(pixels,w,pixels.length/w))return stormRaster(pixels,ideal,w,pixels.length/w,false);
        if(IdealBrightMixed.acceptsRubyPortrait(pixels,w,pixels.length/w))return IdealBrightMixed.raster(pixels,ideal);
        if(IdealWaterShadowInk.acceptsStellarCyan(pixels,w,pixels.length/w))return IdealWaterShadowInk.stellarRaster(pixels,ideal);
        if(IdealGold.acceptsGoldenJade(pixels,w,pixels.length/w))return IdealGold.rasterGoldenJade(pixels,ideal);
        if(IdealGold.acceptsFestivalRoseGold(pixels,w,pixels.length/w))return IdealGold.rasterFestivalRoseGold(pixels,ideal);
        if(IdealBrightMixed.acceptsBluePortrait(pixels,w,pixels.length/w))return IdealBrightMixed.rasterBluePortrait(pixels,ideal);
        boolean dim=acceptsDimCoolMaterial(pixels,w,pixels.length/w);
        if(dim||acceptsMixedLampPortrait(pixels,w,pixels.length/w))return mixedDimRaster(pixels,ideal,w,pixels.length/w);
        return IdealYellowFeedback.select(pixels,p->baseRaster(p,ideal),p->IdealYellowFeedback.base(p,ideal));
    }
    private static byte[] baseRaster(int[] pixels,Panel ideal){
        int w=FrameTools.width(pixels);
        for(int y=0;y<pixels.length/w;y++){
            FrameTools.checkpoint(y);
            for(int x=0,i=y*w;x<w;x++,i++)pixels[i]=target(pixels[i]);
        }
        return ideal.raster(pixels,100,0);
    }
}
