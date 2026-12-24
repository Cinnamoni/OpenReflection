// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Separate deep violet/blue and warm skin material in the Ideal
 * spectral basis. Local opponent adjustments retain dark contour detail,
 * glints and neutral material without shifting the camera LUT. */
final class IdealGemPortrait {
    private IdealGemPortrait(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean accepts(int[]src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,violet=0,blue=0,blush=0,red=0,green=0,warmDark=0,rose=0,gold=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(r-g>14&&r-g<65&&g-b>-12&&g-b<25&&l>90&&l<236)blush++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(l<105&&r-b>9&&g-b>3)warmDark++;
                if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
                if(r-g>7&&g-b>17&&l>100)gold++;
            }
        }
        return roseGemScene(n,dark,bright,rose,violet,blue,red,gold,green)||n>0&&100L*dark>=10L*n&&100L*dark<=55L*n&&100L*bright>=3L*n&&100L*bright<=65L*n
            &&100L*violet>=8L*n&&100L*blue>=12L*n&&100L*blush>=8L*n&&100L*red>=10L*n
            &&100L*green<8L*n&&100L*warmDark<12L*n;
    }
    static boolean acceptsRoseGem(int[]src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,rose=0,violet=0,blue=0,red=0,gold=0,green=0;
        for(int y=top+step;y<bottom-step;y+=step){FrameTools.checkpoint(y-top);for(int x=left+step;x<right-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
            if(l<65)dark++;if(l>185)bright++;if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
            if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;if(b-r>20&&b-g>12&&l>35)blue++;
            if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;if(g-r>8&&g-b>12&&l>40)green++;
        }}
        return roseGemScene(n,dark,bright,rose,violet,blue,red,gold,green);
    }
    /** Rose-dominant bright scenes with violet/blue detail. */
    private static boolean roseGemScene(int n,int dark,int bright,int rose,int violet,int blue,int red,int gold,int green){
        return n>0&&100L*dark>=5L*n&&100L*dark<=20L*n&&100L*bright>=25L*n&&100L*bright<=65L*n
            &&100L*rose>=30L*n&&100L*violet>=8L*n&&100L*blue>=8L*n&&100L*red>=8L*n&&100L*red<=35L*n&&100L*gold<8L*n&&100L*green<5L*n;
    }
    static float roseGemMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g-10)/25f)*ramp((b-g-3)/18f)*ramp((r-b+32)/28f)*ramp((y-45)/32f)*ramp((248-y)/35f);
    }
    /** A red/blue pigment mixture with a bounded white and black shoulder
     * keeps otherwise out-of-gamut magenta and violet distinct. */
    static int roseGemTarget(int t,int c,int[][]pal,float m){
        float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        float red=Math.max(0,(r-g+.6f*Math.max(0,b-g))/112f),blue=Math.max(0,(b-g)/40f);
        float norm=Math.max(.001f,red+blue);red/=norm;blue/=norm;
        float ly=86*blue+88*red,wh=Math.max(0,Math.min(1,(y-ly)/(224-ly))),bk=Math.max(0,Math.min(1,(ly-y)/(ly-48)));
        float f=0.3f*m;int z=0;
        for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=wh*pal[1][k]+bk*pal[0][k]+(1-wh-bk)*(red*pal[3][k]+blue*pal[4][k]);z=(z<<8)|Render.clip(Math.round(u+(p-u)*f));}
        return z|0xff000000;
    }
    static int protectRoseGem(int ink,int c,float[]rgb,int[][]pal,float m){
        if(m<=0)return ink;int y=Quality.luma(c);float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?10000*m:k==5?10000*m:k==0?35000*m*ramp((y-105)/55f):k==1?10000*.3f*m*ramp((105-y)/35f):0);if(d<best){best=d;p=k;}}
        return p;
    }
    static int target(int t,int c,int yellowY,int yellowZ,int blueY,int blueZ){
        int yy=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        float violet=ramp((b-g-8)/30f)*ramp((b-r+7)/30f)*ramp((yy-20)/35f)*ramp((220-yy)/50f);
        float skin=ramp((r-g-8)/22f)*ramp((g-b-1)/17f)*ramp((65-(r-g))/25f)
            *ramp((yy-70)/40f)*ramp((238-yy)/30f);
        float f=.12f*violet,f2=.06f*skin;
        int u=Render.clip(Math.round((t>>8&255)-8*violet)),v=Render.clip(Math.round((t&255)+10*violet));
        float shadowLift=12*ramp((yy-8)/22f)*ramp((100-yy)/35f);
        return Ultra.rgb(Render.clip(Math.round((t>>16&255)+shadowLift+8*violet+3*skin)),
            Render.clip(Math.round(u+(blueY-u)*f+(yellowY-u)*f2)),
            Render.clip(Math.round(v+(blueZ-v)*f+(yellowZ-v)*f2)));
    }
    /** Cool blue/violet clothing and warm points of night illumination. */
    static boolean acceptsFestivalNight(int[]src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,blue=0,cyan=0,violet=0,red=0,gold=0,green=0,warm=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
                if(l<65)dark++;if(l>185)bright++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
                if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
                if(g-r>8&&g-b>12&&l>40)green++;if(l<105&&r-b>9&&g-b>3)warm++;
            }
        }
        return n>0&&100L*dark>=20L*n&&100L*dark<=55L*n&&100L*bright>=3L*n&&100L*bright<=28L*n
            &&100L*blue>=16L*n&&100L*blue<=65L*n&&100L*cyan<=20L*n&&100L*violet>=5L*n&&100L*violet<=25L*n
            &&100L*red>=5L*n&&100L*red<=35L*n&&100L*gold>=2L*n&&100L*gold<=16L*n&&100L*green<=5L*n&&100L*warm<=12L*n;
    }
    static float nightBlueMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-7)/25f)*ramp((b-g-6)/22f)*ramp((b-g-.65f*Math.max(0,g-r))/20f)
            *ramp((y-18)/30f)*ramp((225-y)/50f);
    }
    static float nightGoldMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((r-g-12)/25f)*ramp((g-b-8)/22f)*ramp((y-85)/40f)*ramp((250-y)/25f);
    }
    static int nightBlueTarget(int t,int c,int[][]pal,float m){
        float r=(c>>16&255)-48,g=(c>>8&255)-48,b=(c&255)-48;
        // Red/blue/white triangle, with a small neutral black shoulder.
        float y=Quality.luma(c);
        float black=Math.max(0,Math.min(.65f,(86-y)/38f));
        float rr=(r+48-black*48)/(1-black)-64,gg=(g+48-black*48)/(1-black)-88,bb=(b+48-black*48)/(1-black)-128;
        float red=Math.max(0,.00545211f*rr-.00288292f*gg-.00500271f*bb);
        float white=Math.max(0,.0021307f*rr+.00301132f*gg+.00259947f*bb);
        float norm=Math.max(1,red+white);red/=norm;white/=norm;float blue=1-red-white;
        float f=0.3f*m;int z=0;
        for(int k=0;k<3;k++){
            float u=t>>(16-8*k)&255,p=black*pal[0][k]+(1-black)*(red*pal[3][k]+white*pal[1][k]+blue*pal[4][k]);
            z=(z<<8)|Render.clip(Math.round(u+(p-u)*f+(k==0?0f*m:0)));
        }
        // A continuous dark blue shoulder keeps the bow’s pattern without using bright paper dots.
        float dark=1f*m*ramp((108-y)/36f)*ramp((y-20)/24f);
        if(dark>0){
            float amount=Math.max(0,Math.min(1,(y-35+5f)/54f));
            int zz=0;for(int k=0;k<3;k++){
                float u=z>>(16-8*k)&255,p=(1-amount)*pal[0][k]+amount*pal[4][k];
                zz=(zz<<8)|Render.clip(Math.round(u+(p-u)*dark));
            }z=zz;
        }return z|0xff000000;
    }
    static int nightGoldTarget(int t,int c,int[][]pal,float m){
        float f=0.18f*m;int l=t>>16&255,u=t>>8&255,v=t&255;
        return Ultra.rgb(Render.clip(Math.round(l+3*m)),Render.clip(Math.round(u+(pal[2][1]-u)*f)),Render.clip(Math.round(v+(pal[2][2]-v)*f)));
    }
    static int protectNightFabric(int ink,int c,float[]rgb,int[][]pal,float blue,float gold){
        int y=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
        float cool=ramp((b-r-4)/12f)*ramp((b-g+5)/7f)*ramp((y-20)/35f)*ramp((230-y)/40f);
        float stray=Math.max(blue,cool);
        if((stray>0&&ink!=4)||(ink==1&&y<68)){
            float best=Float.MAX_VALUE;int p=ink;
            for(int k=0;k<6;k++){
                if(k==1&&y<=68)continue;
                float white=40000f*ramp((90-y)/25f);
                float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?85000f*stray:k==5?85000f*.65f*blue:k==0?10000f*blue*ramp((y-70)/55f):k==3?85000f*.04f*blue:k==1?white:0);
                if(d<best){best=d;p=k;}
            }ink=p;
        }
        return ink;
    }

    static byte[] raster(int[] pixels,Panel ideal){return raster(pixels,ideal,false);}
    static byte[] raster(int[] pixels,Panel ideal,boolean nightFabric){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        boolean roseScene=!nightFabric&&acceptsRoseGem(pixels,w,0,0,w,h);
        byte[] raw=new byte[pixels.length/2];
        float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0;
                int t=target(ideal.mapped(IdealLight.target(c)),c,palette[2][1],palette[2][2],palette[4][1],palette[4][2]);
                float rose=roseScene?roseGemMask(c):0;
                if(rose>0)t=roseGemTarget(t,c,palette,rose);
                float blue=nightFabric?nightBlueMask(c):0,gold=nightFabric?nightGoldMask(c):0;
                if(blue>0)t=nightBlueTarget(t,c,palette,blue);if(gold>0)t=nightGoldTarget(t,c,palette,gold);
                float shadow=ramp((95-yy)/50f);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(ideal.choose(key),yy,rgb,palette,4);
                if(nightFabric)ink=protectNightFabric(ink,c,rgb,palette,blue,gold);
                if(roseScene)ink=IdealTone.protectWhite(protectRoseGem(ink,c,rgb,palette,rose),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                float compact=0;
                if(nightFabric&&blue>0){
                    int g1=x>0&&x<w-1?Cartoon.distance(pixels[i-1],pixels[i+1]):0,g2=y>0&&y<h-1?Cartoon.distance(pixels[i-w],pixels[i+w]):0;
                    compact=0.12f*blue*ramp((32-Math.max(g1,g2))/26f);
                }
                if(rose>0){int g1=x>0&&x<w-1?Cartoon.distance(pixels[i-1],pixels[i+1]):0,g2=y>0&&y<h-1?Cartoon.distance(pixels[i-w],pixels[i+w]):0;compact=Math.max(compact,0.6f*rose*ramp((32-Math.max(g1,g2))/26f));}
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-compact);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1-.22f*shadow:1);
                }
                if(compact>0)for(int j=0;j<COMPACT.length;j+=3){
                    int dx=dir*COMPACT[j],dy=COMPACT[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=COMPACT[j+2]/4f*compact;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale*(k==0?1-.22f*shadow:1);
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
}
