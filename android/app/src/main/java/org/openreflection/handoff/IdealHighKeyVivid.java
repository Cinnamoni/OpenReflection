// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** High-key vivid blue and violet material. Preserve opposing rose tones
 * and paper-white highlights without substituting red or green grain
 * into true cobalt/cyan fills. All routing is source-referred. */
final class IdealHighKeyVivid {
 private IdealHighKeyVivid(){}
 static boolean accepts(int[]pixels,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,blue=0,cyan=0,rose=0,violet=0,red=0,gold=0,green=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int c=pixels[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
   if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
   if(r-g>15&&b-g>0&&r>=b-10&&l>55&&l<238)rose++;
   if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
   if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;if(g-r>8&&g-b>12&&l>40)green++;
  }}
  if(n==0||100L*dark<2L*n||100L*dark>16L*n||100L*deep>8L*n||100L*bright<25L*n||100L*bright>58L*n
   ||100L*muted<15L*n||100L*muted>65L*n||100L*blue<38L*n||100L*cyan>=23L*n
   ||100L*rose<5L*n||100L*violet<8L*n||100L*red>=12L*n||100L*gold>=6L*n||100L*green>=5L*n)return false;
  int texture=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int i=y*w+x,c=pixels[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);if(l<=25||l>=240)continue;
   int gap=0;for(int j=0;j<4;j++){int v=pixels[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)];gap=Math.max(gap,Math.max(Math.abs(r-(v>>16&255)),Math.max(Math.abs(g-(v>>8&255)),Math.abs(b-(v&255)))));}
   if(gap>25)texture++;
  }}
  return 100L*texture>=25L*n;
 }
 /** High-key blue/violet colour families, including floral material and
  * near-neutral warm light. Stronger opponent suppression is reserved for
  * distinctly mixed warm/cool or cyan-rich images. */
 static int paleVividRoute(int[]pixels,int w,int h){
  int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,deep=0,bright=0,muted=0,blue=0,cyan=0,violet=0,red=0,gold=0,green=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int c=pixels[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l<35)deep++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
   if(b-r>20&&b-g>12&&l>35)blue++;if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
   if(r-g>4&&b-g>10&&b>=r-7&&l>35&&l<230)violet++;
   if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;if(g-r>8&&g-b>12&&l>40)green++;
  }}
  if(n==0||100L*dark>20L*n||100L*deep>10L*n||(100L*dark>10L*n&&100L*violet<35L*n)
    ||100L*bright<35L*n||100L*bright>65L*n||100L*muted<15L*n||100L*muted>55L*n
    ||100L*blue<30L*n||100L*cyan>=35L*n||100L*violet<8L*n||100L*red>=12L*n||100L*gold>=10L*n||100L*green>=8L*n)return 0;
  int texture=0;
  for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
   int i=y*w+x,c=pixels[i],l=Quality.luma(c);if(l<=25||l>=240)continue;
   int gap=0;for(int j=0;j<4;j++)gap=Math.max(gap,Cartoon.distance(c,pixels[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)]));
   if(gap>25)texture++;
  }}
  if(100L*texture<20L*n)return 0;
  return 100L*cyan>=20L*n?3:100L*gold>=3L*n?2:1;
 }
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static float violet(int c){int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);return ramp((r-g-8)/30f)*ramp((b-g-12)/32f)*ramp((Math.max(r,b)-100)/50f)*ramp((y-35)/30f)*ramp((245-y)/35f);}
 static float cyan(int c){int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c);return ramp((g-r-12)/25f)*ramp((b-r-16)/25f)*ramp((b-g+25)/25f)*ramp((y-50)/30f)*ramp((252-y)/25f);}
 static int guard(int ink,int c,float[]rgb,int[][]pal,float vm,float cm,float greenS){
  if(vm<=0&&cm<=0)return ink;if(ink!=2&&ink!=5&&!(ink==3&&cm>0))return ink;
  float y=Quality.luma(c),best=Float.MAX_VALUE;int chosen=ink;
  for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==2?40000*(vm+cm):k==5?35000*vm+12000*cm*(1-greenS):k==3?22000*cm:k==1?16000*Math.max(vm,cm)*ramp((120-y)/50f):0);if(d<best){best=d;chosen=k;}}
  return chosen;
 }
 static byte[] raster(int[]pixels,Panel ideal){return IdealCoolKnit.raster(pixels,ideal,true);}
}
