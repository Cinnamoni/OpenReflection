// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import static org.openreflection.handoff.IdealLight.*;

/** Mixed saturated warm/blue/violet artwork with reflective highlights.
 * Preserve source-referred lavender, gold and neutral separations, and
 * suppress isolated opposing pigment in shaded material. */
final class IdealPrismaticMaterial {
 private IdealPrismaticMaterial(){}
 static boolean accepts(int[]p,int w,int h){
  int s=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,rose=0,violet=0,cyan=0,blue=0,green=0,red=0,gold=0,texture=0,flat=0;
  for(int y=s;y<h-s;y+=s){FrameTools.checkpoint(y);for(int x=s;x<w-s;x+=s){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
   if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
   if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
   if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
   if(b-r>20&&b-g>12&&l>35)blue++;
   if(g-r>8&&g-b>12&&l>40)green++;if(r-g>32&&r-b>35&&l>48)red++;
   if(r-g>7&&g-b>17&&l>100)gold++;
   int gap=Math.max(Math.max(Cartoon.distance(c,p[i-s]),Cartoon.distance(c,p[i+s])),Math.max(Cartoon.distance(c,p[i-s*w]),Cartoon.distance(c,p[i+s*w])));
   if(l>25&&l<240&&gap>25)texture++;if(gap<10&&l>45&&l<240)flat++;
  }}
  // Require a real mixture of cool, warm, violet and gold tones, rather
  // than light pastel portraits, almost-monochrome or flat cel art.
  if(n>0&&100L*dark<=20L*n&&100L*bright>=4L*n&&100L*bright<=38L*n
      &&100L*muted<=45L*n&&100L*rose>=30L*n&&100L*rose<=75L*n
      &&100L*violet>=18L*n&&100L*red>=25L*n&&100L*red<=65L*n&&100L*cyan<=8L*n&&100L*green<=5L*n
      &&100L*gold<=8L*n&&100L*flat>=55L*n)return true;
  return n>0&&100L*dark>=8L*n&&100L*dark<=35L*n&&100L*bright>=15L*n&&100L*bright<=50L*n
    &&100L*muted>=20L*n&&100L*muted<=60L*n&&100L*rose>=10L*n&&100L*rose<=35L*n
    &&100L*violet>=9L*n&&100L*violet<=35L*n&&100L*cyan>=3L*n&&100L*cyan<=25L*n
    &&100L*blue>=15L*n&&100L*blue<=45L*n&&100L*red>=6L*n&&100L*red<=25L*n
    &&100L*gold>=4L*n&&100L*gold<=20L*n&&100L*green<=8L*n&&100L*texture>=35L*n;
 }
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static int lavenderTarget(int t,int c,int[][]pal,float f,float extraRed){
  float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c),h=(r-g)/Math.max(1,b-g);
  float red=Math.max(.08f,Math.min(.9f,(24+40*h)/(136+40*h)+extraRed*ramp((r-g-4)/24f))),blue=1-red,ly=86+2*red;
  float wh=Math.max(0,Math.min(1,(y-ly)/136f)),bk=Math.max(0,Math.min(1,(ly-y)/38f));int z=0;
  for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,v=wh*pal[1][k]+bk*pal[0][k]+(1-wh-bk)*(red*pal[3][k]+blue*pal[4][k]);z=z<<8|Render.clip(Math.round(u+(v-u)*f));}
  return z|0xff000000;
 }
    static byte[] raster(int[]pixels,Panel ideal){
        int w=FrameTools.width(pixels),h=pixels.length/w;
        final float pen=75000,whitePen=110000,neutralStrength=1.4f,skinStrength=.8f,neutralPenalty=3f,greenS=.25f,warmS=.3f,spread=90,compactFloor=.9f,roseS=.35f,scarletS=.5f,violetS=.9f,blueS=.75f,blueGreen=.1f,blueLift=0,violetGuard=.4f,yellowGuard=500000,darkRedGuard=100000,greenGuard=60000,violetRed=.15f,violetMix=.5f,blueAttenuation=.5f;
        byte[] raw=new byte[pixels.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];
        int[][] palette=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)palette[n][k]=ideal.component(n,k);
        int[] fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
        // Render-local, direct-mapped cache. Key equality is exact; collisions
        // merely recompute. Quantization and residual transport remain uncached.
        final int cacheSize=16384, stride=14;
        int[] cacheKeys=new int[cacheSize],cacheTargets=new int[cacheSize];
        boolean[] cacheValid=new boolean[cacheSize];
        float[] cacheMasks=new float[cacheSize*stride];
        for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;
            for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,q=(x+1)*3,c=pixels[i],yy=Quality.luma(c),key=0,t;
                int hash=c*0x9e3779b9;hash^=hash>>>16;int slot=hash&(cacheSize-1),a=slot*stride;
                float sh,lift,m,rose,violet,deep,neutral,sage,gr,skin,dark,guard,cool,yellowProtect;
                if(cacheValid[slot]&&cacheKeys[slot]==c){
                    t=cacheTargets[slot];sh=cacheMasks[a];lift=cacheMasks[a+1];m=cacheMasks[a+2];rose=cacheMasks[a+3];
                    violet=cacheMasks[a+4];deep=cacheMasks[a+5];neutral=cacheMasks[a+6];sage=cacheMasks[a+7];
                    gr=cacheMasks[a+8];skin=cacheMasks[a+9];dark=cacheMasks[a+10];guard=cacheMasks[a+11];
                    cool=cacheMasks[a+12];yellowProtect=cacheMasks[a+13];
                }else{
                t=ideal.mapped(IdealLight.target(c));
                sh=ramp((95-yy)/50f);lift=12f*ramp((yy-8)/22f)*ramp((100-yy)/35f);
                float localViolet=IdealBrightMixed.festivalVioletMask(c);
                m=rainBlueMask(c)*blueS*(1-blueAttenuation*localViolet);rose=rainRoseMask(c)*roseS;float warm=rainWarmMask(c)*warmS;
                if(m>0)t=rainBlueTarget(t,c,palette,m,blueGreen,blueLift);if(rose>0)t=rainRoseTarget(t,c,palette,rose);
                float scarlet=IdealBrightMixed.rubyScarletMask(c)*scarletS,blush=IdealBrightMixed.rubyBlushMask(c)*scarletS;
                if(scarlet>0||blush>0)t=IdealBrightMixed.rubyTarget(t,c,palette,scarlet,blush);
                violet=localViolet*violetS;if(violet>0)t=IdealBrightMixed.festivalVioletTarget(t,c,palette,violet);
                if(localViolet>0&&violetMix>0)t=lavenderTarget(t,c,palette,localViolet*violetMix,violetRed);if(warm>0)t=rainWarmTarget(t,c,palette,warm,6f);
                deep=duskBlueMask(c)*ramp((110-yy)/45f)*0.65f;
                if(deep>0)t=duskBlueTarget(t,c,palette,deep,10f);
                neutral=IdealNeutralPigment.mask(c)*neutralStrength;
                sage=stormSageMask(c)*0.3f;
                if(sage>0)t=stormSageTarget(t,c,palette,sage);
                gr=clearGreenMask(c)*greenS;if(gr>0)t=clearGreenTarget(t,c,palette,gr,5,0.15f);

                if(neutral>0)t=IdealNeutralPigment.target(t,c,palette,neutral);
                skin=IdealWarmToneInk.mask(c)*skinStrength;if(skin>0)t=IdealWarmToneInk.target(t,c,palette,skin);
                dark=darkDuskCoatMask(c)*0.9f;
                guard=ramp(((c&255)-(c>>16&255)-5)/20f)*ramp((120-yy)/55f);
                cool=ramp((Math.min(c>>8&255,c&255)-(c>>16&255)+10)/18f)*ramp((120-yy)/28f);
                yellowProtect=ramp(((c&255)-(c>>16&255)+12)/14f)*ramp(((c>>8&255)-(c>>16&255)+12)/14f)*ramp((135-yy)/32f);
                cacheKeys[slot]=c;cacheTargets[slot]=t;cacheValid[slot]=true;
                cacheMasks[a]=sh;cacheMasks[a+1]=lift;cacheMasks[a+2]=m;cacheMasks[a+3]=rose;
                cacheMasks[a+4]=violet;cacheMasks[a+5]=deep;cacheMasks[a+6]=neutral;cacheMasks[a+7]=sage;
                cacheMasks[a+8]=gr;cacheMasks[a+9]=skin;cacheMasks[a+10]=dark;cacheMasks[a+11]=guard;
                cacheMasks[a+12]=cool;cacheMasks[a+13]=yellowProtect;
                }
                for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]+(k==0?lift:0)));key=(key<<6)|((int)rgb[k]>>2);}
                int ink=IdealTone.protectWhite(protectRain(ideal.choose(key),c,rgb,palette,m,rose,65000f),yy,rgb,palette,16);
                ink=IdealNeutralPigment.choose(ink,c,rgb,palette,neutral*neutralPenalty);
                if(sage>0)ink=protectStormSage(ink,rgb,palette,sage);if(gr>0)ink=protectClearGrass(ink,c,rgb,palette,gr,18000f);

                if(violet>0&&violetGuard>0)ink=IdealTone.protectWhite(IdealBrightMixed.protectFestivalViolet(ink,c,rgb,palette,violet*violetGuard),yy,rgb,palette,16);
                ink=IdealTone.protectWhite(protectDarkDuskCoat(ink,c,rgb,palette,dark),yy,rgb,palette,16);
                if(guard>0&&(ink==2||ink==5||ink==3)){
                    float best=Float.MAX_VALUE;int chosen=ink;
                    for(int k=0;k<6;k++){float cost=IdealWarmToneInk.distance(rgb,palette[k])+guard*(k==2?90000f:k==5?30000f:k==3?30000f*.65f:k==1?25000f*ramp((90-yy)/40f):0);if(cost<best){best=cost;chosen=k;}}
                    ink=IdealTone.protectWhite(chosen,yy,rgb,palette,16);
                }
                // Source-local hue guard; do not suppress genuine warm trim.
                if((pen>0&&cool>0&&(ink==2||ink==3||ink==5))||(ink==1&&yy<108)||(ink==2&&yellowGuard*yellowProtect>0)||(ink==3&&darkRedGuard*yellowProtect>0)||(ink==5&&greenGuard>0&&yellowProtect>0)){
                    float best=Float.MAX_VALUE;int chosen=ink;
                    for(int k=0;k<6;k++){float cost=IdealWarmToneInk.distance(rgb,palette[k])+cool*(k==2?pen:k==3?pen*.6f:k==5?15000f*ramp(((c&255)-(c>>8&255)+5)/22f):0)+(k==1?whitePen*ramp((110-yy)/28f):0)+(k==2?yellowGuard*yellowProtect:k==3?darkRedGuard*yellowProtect:k==5?greenGuard*yellowProtect*ramp(((c&255)-(c>>8&255)+8)/26f):0);if(cost<best){best=cost;chosen=k;}}
                    ink=IdealTone.protectWhite(chosen,yy,rgb,palette,16);
                }
                ink=IdealWarmToneInk.choose(ink,c,rgb,palette,skin);
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
                int g1=0,g2=0;if(x>0&&x<w-1)g1=Cartoon.distance(pixels[i-1],pixels[i+1]);if(y>0&&y<h-1)g2=Cartoon.distance(pixels[i-w],pixels[i+w]);
                float f=Math.min(1,Math.max(compactFloor,Math.max(0.85f*Math.max(Math.max(Math.max(m,deep),rose),.45f*neutral),Math.max(.8f*dark,.6f*gr)))*ramp((spread-Math.max(g1,g2))/Math.max(1,spread-5)));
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
}
