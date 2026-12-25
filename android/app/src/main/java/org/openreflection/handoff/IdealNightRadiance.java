// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
import static org.openreflection.handoff.IdealLight.*;

/** Source-referred night cyan/blue radiance on the six-pigment Ideal palette.
 * Preserve luminous fine points and warm lights, avoid white and opposing
 * pigment in shaded cool material; do not use camera-derived adjustments. */
final class IdealNightRadiance {
 private IdealNightRadiance(){}
 static boolean accepts(int[]p,int w,int h){return route(p,w,h)>0;}
 static int route(int[]p,int w,int h){
  int s=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,cyan=0,blue=0,green=0,red=0,gold=0,cool=0,texture=0;
  for(int y=s;y<h-s;y+=s){FrameTools.checkpoint(y);for(int x=s;x<w-s;x+=s){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
   if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
   if(b-r>20&&b-g>12&&l>35)blue++;
   if(g-r>8&&g-b>12&&l>40)green++;if(r-g>32&&r-b>35&&l>48)red++;
   if(r-g>7&&g-b>17&&l>100)gold++;if(l<100&&b-r>8&&b-g>3)cool++;
   int gap=Math.max(Math.max(Cartoon.distance(c,p[i-s]),Cartoon.distance(c,p[i+s])),Math.max(Cartoon.distance(c,p[i-s*w]),Cartoon.distance(c,p[i+s*w])));
   if(l>25&&l<240&&gap>25)texture++;
  }}
  // Radiant high-chroma night scenes, not muted interiors or low-contrast dusk.
  boolean family=n>0&&100L*dark>=40L*n&&100L*dark<=70L*n&&100L*deep<=35L*n
    &&100L*bright<=12L*n&&100L*muted<=25L*n
    &&100L*blue>=65L*n&&100L*cyan>=15L*n&&100L*cyan<=65L*n
    &&100L*green<=5L*n&&100L*red<=5L*n&&100L*gold<=5L*n&&100L*cool>=60L*n
    &&(100L*bright>=3L*n||100L*muted<=10L*n||100L*texture>=30L*n);
  // Dim blue nights with few bright pixels benefit from the same spectral
  // ray, but need tighter opposing-ink selection and stronger shadow control.
  return !family?0:100L*bright>=n?1:2;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static float cyanMask(int c){int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);return ramp((g-r-8)/24f)*ramp((b-r-10)/32f)*ramp((g-b+65)/50f)*ramp((y-30)/30f)*ramp((252-y)/30f);}
 static int aquaTarget(int t,int c,int[][]pal,float m,float maxGreen,float lift,float whiteShift){
  float r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c)+lift;
  float gr=Math.max(0,Math.min(maxGreen,(g-b+58)/125f)),bl=1-gr,ly=pal[4][0]*bl+pal[5][0]*gr;
  float wh=Math.max(0,Math.min(.9f,(y-ly-whiteShift)/(224-ly))),bk=Math.max(0,Math.min(1,(ly-y)/(ly-48)));
  int z=0;for(int k=0;k<3;k++){float u=t>>(16-8*k)&255,v=wh*pal[1][k]+bk*pal[0][k]+(1-wh-bk)*(bl*pal[4][k]+gr*pal[5][k]);z=z<<8|Render.clip(Math.round(u+(v-u)*m));}return z|0xff000000;
 }
 static byte[] raster(int[]p,Panel ideal){return raster(p,ideal,false);}
 static byte[] raster(int[]p,Panel ideal,boolean dim){
  final float starLift=dim?0:2,starBoost=6,aquaS=.65f,greenMax=dim?.35f:.5f,aquaLift=0,whiteShift=dim?20:15,whiteP=dim?150000:100000,pen=dim?180000:150000,compactS=dim?.85f:.65f,blueWhiteShift=dim?.3f:.2f,yPen=dim?1200000:900000,gPen=dim?100000:45000;
  int w=FrameTools.width(p),h=p.length/w;byte[] raw=new byte[p.length/2];float[] row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=dim?new float[3]:null;int[][]pal=new int[6][3];for(int i=0;i<6;i++)for(int k=0;k<3;k++)pal[i][k]=ideal.component(i,k);
  int[] fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
   int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),key=0,t=ideal.mapped(IdealLight.target(c)),r=c>>16&255,g=c>>8&255,b=c&255;
   float m=duskBlueMask(c),violet=duskVioletMask(c),aqua=cyanMask(c)*aquaS,star=0;
   if(x>1&&x<w-2&&y>1&&y<h-2){float around=(Quality.luma(p[i-2])+Quality.luma(p[i+2])+Quality.luma(p[i-2*w])+Quality.luma(p[i+2*w]))*.25f;star=ramp((yy-around-9)/25f)*ramp((yy-40)/28f);}
   if(m>0)t=duskBlueTarget(t,c,pal,m,(starLift+starBoost*star)*ramp((110-yy)/45f));if(violet>0)t=duskVioletTarget(t,c,pal,violet);
   if(aqua>0)t=aquaTarget(t,c,pal,aqua,greenMax,aquaLift,whiteShift);
   float vividBlue=m*ramp((b-r-40)/60f)*ramp((b-g-20)/50f)*ramp((yy-70)/50f)*ramp((240-yy)/40f);
   if(vividBlue>0&&blueWhiteShift!=0){
    int z=0;for(int k=0;k<3;k++){float u=t>>(16-8*k)&255;z=z<<8|Render.clip(Math.round(u+(pal[4][k]-u)*vividBlue*blueWhiteShift));}t=z|0xff000000;
   }
   if(dim){float l=4*ramp((yy-90)/45f)*ramp((248-yy)/28f)-2*ramp((58-yy)/30f);t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+l)),t>>8&255,t&255);}
   int gap=0;if(x>0&&x<w-1)gap=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)gap=Math.max(gap,Cartoon.distance(p[i-w],p[i+w]));
   // Break repeated blue/black and blue/paper thresholds only in smooth
   // dim source regions. Keep the original residual for error transport.
   float jit=dim?.18f*IdealMintGrain.blueNoiseThreshold(x,y)*ramp((20-gap)/17f)*ramp((yy-16)/18f)*ramp((246-yy)/30f):0;
   for(int k=0;k<3;k++){
    rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));
    if(dim){pure[k]=rgb[k];float axis=yy<110?pal[4][k]-pal[0][k]:pal[1][k]-pal[4][k];rgb[k]=Math.max(0,Math.min(255,rgb[k]+jit*axis));}
    key=key<<6|((int)rgb[k]>>2);
   }
   int ink=IdealTone.protectWhite(protectBlueDusk(ideal.choose(key),c,rgb,pal,m*(1-aqua*.7f),violet),yy,rgb,pal,16);
   float cool=ramp((b-r-5)/25f),dark=cool*ramp((125-yy)/40f),greenGuard=dark*ramp((b-g-1)/25f);
   float yellowProtect=dim?Math.max(ramp((b-r+12)/14f)*ramp((g-r+12)/14f),ramp((b-r+7)/12f))*ramp((145-yy)/22f):ramp((b-r+12)/14f)*ramp((g-r+12)/14f)*ramp((130-yy)/25f);
   // Bright yellow in source-cool material is conspicuous on reflective paper.
   if(((ink==2||ink==3||ink==5)&&cool>0)||(ink==1&&dark>0)||(ink==2&&yellowProtect>0)){
    float best=Float.MAX_VALUE;int choose=ink;
    for(int k=0;k<6;k++){if(dim&&k==1&&yy<=68)continue;float d=IdealWarmToneInk.distance(rgb,pal[k])+pen*dark*(k==2?1:k==3?.8f:k==5?greenGuard:0)+(k==2?yPen*yellowProtect:k==5?cool*gPen*ramp((b-g-12)/28f)*ramp((140-yy)/45f):0)+(k==1?whiteP*dark*ramp(((dim?115:110)-yy)/40f)*(1-.75f*star):0);if(d<best){best=d;choose=k;}}// Keep the same source-aware ink costs when forbidding deep white.
    // An unconstrained second pass could reintroduce the yellow it just rejected.
    ink=dim?choose:IdealTone.protectWhite(choose,yy,rgb,pal,16);
   }
   if(dim)for(int k=0;k<3;k++)rgb[k]=pure[k];
   raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
   float f=Math.min(1,compactS*Math.max(Math.max(m,aqua),violet)*(dim?ramp((65-gap)/60f):ramp((35-gap)/30f)));
   for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[] dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale;}
   if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale;}
  }float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
  for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];return raw;
 }
}
