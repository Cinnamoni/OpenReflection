// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Preserve cool reflected light and silver/navy separation across
 * broadly shaded low-chroma palettes. Darker scenes receive less luminance
 * lift and more opponent correction; true highlights and warm hues remain
 * outside the local target masks. */
final class IdealCoolRim {
    private IdealCoolRim(){}
    private static final int[] COMPACT={1,0,2,-1,1,1,0,1,1};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static int route(int[] src,int w,int left,int top,int right,int bottom){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,neutral=0,cyan=0,blue=0,green=0,red=0,gold=0,skin=0;
        for(int y=top+step;y<bottom-step;y+=step){
            FrameTools.checkpoint(y-top);
            for(int x=left+step;x<right-step;x+=step){
                int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
                n++;
                if(l<65)dark++;
                if(l>185)bright++;
                if(span<38)muted++;
                if(span<12)neutral++;
                if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
                if(b-r>20&&b-g>12&&l>35)blue++;
                if(g-r>8&&g-b>12&&l>40)green++;
                if(r-g>32&&r-b>35&&l>48)red++;
                if(r-g>7&&g-b>17&&l>100)gold++;
                if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
            }
        }
        if(n==0||100L*dark<8L*n||100L*dark>40L*n||100L*bright<12L*n||100L*bright>55L*n
            ||100L*muted<55L*n||100L*neutral<8L*n||100L*cyan<20L*n||100L*cyan>65L*n
            ||100L*blue<10L*n||100L*blue>50L*n||100L*red>=5L*n||100L*green>=5L*n
            ||100L*gold>=6L*n||100L*skin>=8L*n)return 0;
        return 100L*dark>=30L*n?2:1;
    }
    static float coolMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-2)/16f)*ramp((b-g+3)/13f)*ramp((y-18)/32f)*ramp((245-y)/28f);
    }
    static float silverMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-1)/14f)*ramp((g-r-1)/12f)*ramp((y-95)/38f)*ramp((249-y)/30f)*ramp((48-Cartoon.spread(r,g,b))/24f);
    }
    static int target(int t,int c,int[][] pal,int route){
        float cool=coolMask(c),silver=silverMask(c),f=.10f*cool;
        int l=t>>16&255,u=t>>8&255,v=t&255;
        float dl=(route==2?5:10)*Math.max(cool,silver),mix=.05f*silver;
        f=Math.max(f,mix);
        return Ultra.rgb(Render.clip(Math.round(l+dl)),Render.clip(Math.round(u+(pal[4][1]-u)*f-8f*Math.max(cool,silver))),Render.clip(Math.round(v+(pal[4][2]-v)*f+(route==2?8f:4f)*Math.max(cool,silver))));
    }
    /** Mid/high-key cool material against a neutral light field. Very
     * high-key illustrations retain the earlier cool-rim method so that
     * cyan glints and pale hair highlights are not over-neutralized. */
    static boolean acceptsSnowRim(int[] src,int w,int h){
        int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,neutral=0,muted=0,cyan=0,blue=0,gold=0,red=0,green=0,skin=0;
        for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
            int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);n++;
            if(l<65)dark++;if(l>185)bright++;if(span<38)muted++;if(span<12)neutral++;
            if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;if(b-r>20&&b-g>12&&l>35)blue++;
            if(r-g>7&&g-b>17&&l>100)gold++;if(r-g>32&&r-b>35&&l>48)red++;if(g-r>8&&g-b>12&&l>40)green++;
            if(r-g>7&&r-g<44&&g-b>-5&&g-b<36&&l>100&&l<238)skin++;
        }}
        return n>0&&100L*dark>=5L*n&&100L*dark<=22L*n&&100L*bright>=30L*n&&100L*bright<=49L*n
            &&100L*muted>=45L*n&&100L*neutral>=18L*n&&100L*cyan>=20L*n&&100L*cyan<=58L*n&&100L*blue>=20L*n
            &&100L*red<3L*n&&100L*green<3L*n&&100L*gold<4L*n&&100L*skin<8L*n;
    }
    static float snowRimBlueMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((b-r-5)/25f)*ramp((b-g+6)/22f)*ramp((y-18)/30f)*ramp((245-y)/35f);
    }
    static float snowRimNeutralMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);
        return ramp((22-Cartoon.spread(r,g,b))/19f)*ramp((y-115)/45f)*ramp((248-y)/35f);
    }
    static int snowRimBlueTarget(int t,int c,int[][]pal,float m,float greenMax,float light){
        float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c)+light*m;
        float green=Math.max(0,Math.min(greenMax,(36-(b-g))/65f)),blue=1-green,ly=86+10*green;
        float white=Math.max(0,Math.min(.8f,(y-ly)/(224-ly))),black=Math.max(0,Math.min(1,(ly-y)/(ly-48)));
        int z=0;for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=white*pal[1][k]+black*pal[0][k]+(1-white-black)*(green*pal[5][k]+blue*pal[4][k]);z=(z<<8)|Render.clip(Math.round(u+(p-u)*m));}return z|0xff000000;
    }
    static int snowRimNeutralTarget(int t,int c,int[][]pal,float m,float light){
        float y=Quality.luma(c)+light*m,white=Math.max(0,Math.min(1,(y-48)/176f));int z=0;
        for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,p=white*pal[1][k]+(1-white)*pal[0][k];z=(z<<8)|Render.clip(Math.round(u+(p-u)*m));}return z|0xff000000;
    }
    static int protectSnowRim(int ink,int c,float[]rgb,int[][]pal,float m,float neutral,float pen){
        if(m<=0&&neutral<=0)return ink;int y=Quality.luma(c);float best=Float.MAX_VALUE;int p=ink;
        for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?pen*m+.8f*pen*neutral:k==5?.65f*pen*m+.7f*pen*neutral:k==3?.5f*pen*m+.6f*pen*neutral:k==4?.4f*pen*neutral:k==0?0.5f*pen*m*ramp((y-68)/45f):k==1?.4f*pen*m*ramp((103-y)/40f):0);if(d<best){best=d;p=k;}}return p;
    }
    static byte[] raster(int[] pixels,Panel ideal,int route){
        int w=FrameTools.width(pixels),h=pixels.length/w;boolean snow=route==1&&acceptsSnowRim(pixels,w,h);
        byte[] raw=new byte[pixels.length/2];
        float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];
        for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0;
                int t=target(ideal.mapped(IdealLight.target(c)),c,palette,route);
                float m=snow?snowRimBlueMask(c):0,neutral=snow?snowRimNeutralMask(c)*0.65f:0;
                if(m>0)t=snowRimBlueTarget(t,c,palette,m,0.1f,0f);if(neutral>0)t=snowRimNeutralTarget(t,c,palette,neutral,10f);
                for(int k=0;k<3;k++){
                    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
                    key=(key<<6)|((int)rgb[k]>>2);
                }
                int ink=IdealTone.protectWhite(snow?protectSnowRim(ideal.choose(key),c,rgb,palette,m,neutral,65000f):ideal.choose(key),yy,rgb,palette,16);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;
                if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);
                if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=(snow?Math.max(.40f*Math.max(coolMask(c),silverMask(c)),0.8f*Math.max(m,neutral)):.40f*Math.max(coolMask(c),silverMask(c)))*ramp((35-Math.max(g1,g2))/30f);
                for(int j=0;j<fs.length;j+=3){
                    int dx=dir*fs[j],dy=fs[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
                if(f>0)for(int j=0;j<COMPACT.length;j+=3){
                    int dx=dir*COMPACT[j],dy=COMPACT[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float scale=COMPACT[j+2]/4f*f;float[]dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-palette[ink][k])*scale;
                }
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
        for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }

}
