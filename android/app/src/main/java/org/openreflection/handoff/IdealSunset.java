// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Preserve amber light in broadly warm shaded material while
 * retaining existing Ideal light and shadow compensation. Local gold
 * and blue spectral anchors keep contrast and avoid red cloud casts. */
final class IdealSunset {
    private IdealSunset(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[] src,int w,int left,int top,int right,int bottom){
        return route(src,w,left,top,right,bottom)>0;
    }
    static int route(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,gold=0,warmDark=0,red=0,cyan=0,green=0,neutral=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(Cartoon.spread(r,g,b)<38)muted++;
                if(Cartoon.spread(r,g,b)<12)neutral++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(l<105&&r-b>9&&g-b>3)warmDark++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(g-r>8&&g-b>12&&l>40)green++;
            }
        }
        if(n>0&&100L*dark>=18L*n&&100L*dark<=50L*n&&100L*bright<=18L*n
            &&100L*gold>=22L*n&&100L*warmDark>=18L*n&&100L*red>=10L*n
            &&100L*cyan<=12L*n&&100L*green<=8L*n&&100L*muted>=20L*n&&100L*muted<=70L*n){
            // Near-monochromatic amber atmosphere: reduce excess lifted
            // shadows and disrupt coherent grain in smooth golden gradients.
            // Exclude mixed cool/green materials from this change.
            return 100L*warmDark>=30L*n&&100L*gold>=26L*n&&100L*neutral<15L*n
                &&100L*cyan<3L*n&&100L*green<3L*n?3:1;
        }
        // A brighter warm scene also contains softer cloth and skin.
        // Retain the old sunset path and select a gentler chromatic
        // shoulder only for substantial mixed warm and neutral material.
        return n>0&&100L*dark>=20L*n&&100L*dark<=50L*n&&100L*bright>18L*n&&100L*bright<=35L*n
            &&100L*gold>=15L*n&&100L*warmDark>=15L*n&&100L*red>=12L*n
            &&100L*cyan<=8L*n&&100L*green<=8L*n&&100L*muted>=35L*n&&100L*muted<=70L*n&&100L*neutral>=10L*n?2:0;
    }
    static float goldMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((g-b-8)/25f)*ramp((r-g-3)/15f)*ramp((y-75)/35f)*ramp((248-y)/28f);
    }
    static float coolMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-2)/18f)*ramp((b-g+2)/15f)*ramp((y-30)/30f)*ramp((150-y)/40f);
    }
    static int target(int t,int c,int[][] palette){
        float gold=goldMask(c),cool=coolMask(c),f=.20f*gold,f2=.08f*cool;
        float dl=6f*gold;
        int l=t>>16&255,u=t>>8&255,v=t&255;
        return Ultra.rgb(Render.clip(Math.round(l+dl)),Render.clip(Math.round(u+(palette[2][1]-u)*f+(palette[4][1]-u)*f2)),Render.clip(Math.round(v+(palette[2][2]-v)*f+(palette[4][2]-v)*f2)));
    }
    static int brightTarget(int t,int c,int[][] palette){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float gold=goldMask(c);
        float skin=ramp((r-g-5)/12f)*ramp((48-(r-g))/12f)*ramp((g-b+4)/15f)*ramp((40-(g-b))/15f)
            *ramp((y-100)/30f)*ramp((248-y)/25f);
        float f=.20f*gold*(1-.60f*skin);
        int l=t>>16&255,u=t>>8&255,v=t&255;
        return Ultra.rgb(Render.clip(Math.round(l+12*gold)),Render.clip(Math.round(u+(palette[2][1]-u)*f)),
            Render.clip(Math.round(v+(palette[2][2]-v)*f)));
    }
    // Deterministic, zero-centered threshold perturbation. It affects
    // only pigment selection, never the continuous error being diffused.
    private static float decorrelate(int x,int y){
        int z=x*0x632be5ab^y*0x85157af5;
        z^=z>>>16;z*=0x7feb352d;z^=z>>>15;z*=0x846ca68b;z^=z>>>16;
        return ((z>>>8)&65535)/32767.5f-1f;
    }
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route){return raster(pixels,ideal,light,route,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean light,int route,boolean shadedFoliage){
        return raster(pixels,ideal,light,route,shadedFoliage,false);
    }
    static byte[] refined(int[]pixels,Panel ideal,boolean light,int route,boolean shadedFoliage){
        if(!light||route!=3||shadedFoliage)return raster(pixels,ideal,light,route,shadedFoliage);
        return IdealWarmArmorProof.select(pixels,p->raster(p,ideal,true,3,false,false),p->raster(p,ideal,true,3,false,true));
    }
    private static byte[] raster(int[] pixels,Panel ideal,boolean light,int route,boolean shadedFoliage,boolean refine){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        byte[] raw=new byte[pixels.length/2];
        float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0;
                int mapped=ideal.mapped(light?IdealLight.target(c):c);
                int t=route==2?brightTarget(mapped,c,palette):target(mapped,c,palette); float lift=(refine?8:route==3?11:12)*ramp((yy-8)/22f)*ramp((100-yy)/35f);float shadow=ramp((95-yy)/50f);
                float noise=0;
                if(route==3&&x>0&&x<w-1&&y>0&&y<h-1){
                    int edge=Math.max(Cartoon.distance(pixels[i-1],pixels[i+1]),Cartoon.distance(pixels[i-w],pixels[i+w]));
                    noise=decorrelate(x,y)*ramp((30-edge)/25f)*goldMask(c)*(refine?4f:8f);
                }
                float leaf=shadedFoliage?IdealShadow.shadedLeafMask(c):0,rust=shadedFoliage?IdealShadow.shadedRustMask(c):0;
                if(leaf>0)t=IdealShadow.shadedLeafTarget(t,c,palette,leaf);if(rust>0)t=IdealShadow.shadedRustTarget(t,c,palette,rust);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]+(k==0?lift:0)));
                    key=(key<<6)|((k==0&&noise!=0?Render.clip((int)(rgb[k]+noise)):(int)rgb[k])>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,16);
                float warm=0;
                if(refine){
                 int r=c>>16&255,g=c>>8&255,b=c&255;
                 warm=ramp((r-b-6)/18f)*ramp((g-b-2)/15f)*ramp((125-yy)/40f);
                 if(warm>0&&(ink==4||ink==5)){
                  float best=Float.MAX_VALUE;int pick=ink;for(int k=0;k<6;k++){if(k==1&&yy<68)continue;float cost=IdealCoolShadowInk.distance(rgb,palette[k])+warm*(k==4?2000f:k==5?6000f:0)+(k==1?30000*ramp((112-yy)/35f):0);if(cost<best){best=cost;pick=k;}}ink=pick;
                 }
                }
                if(shadedFoliage)ink=IdealShadow.protectShadedFoliage(ink,c,rgb,palette,leaf,rust);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=(refine?Math.max(.7f*Math.max(.3f,Math.max(warm,Math.max(goldMask(c),coolMask(c)))),0.3f*Math.max(leaf,rust)):
                    Math.max(.4f*Math.max(goldMask(c),coolMask(c)),0.3f*Math.max(leaf,rust)))*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1-(route==3?0.24f:.22f)*shadow:1);
                }
                if(f>0)for(int j=0;j<COMPACT.length;j+=3){
                    int dx=dir*COMPACT[j],dy=COMPACT[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=COMPACT[j+2]/4f*f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1-(route==3?0.24f:.22f)*shadow:1);
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }

}
