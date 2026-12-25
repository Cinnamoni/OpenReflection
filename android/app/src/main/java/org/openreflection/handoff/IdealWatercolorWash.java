// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Bright textured washes with multiple warm and green pigment families.
 * Reject single-colour washes, strongly blue/violet art and dark material. */
final class IdealWatercolorWash {
 private IdealWatercolorWash(){}
 static boolean accepts(int[]src,int w,int h){
    int step=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,muted=0,red=0,gold=0,green=0,cyan=0,blue=0;
    for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
        int c=src[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
        if(l<65)dark++;if(l>185)bright++;if(Cartoon.spread(r,g,b)<38)muted++;
        if(r-g>32&&r-b>35&&l>48)red++;if(r-g>7&&g-b>17&&l>100)gold++;
        if(g-r>8&&g-b>12&&l>40)green++;
        if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;if(b-r>20&&b-g>12&&l>35)blue++;
    }}
    if(n==0||100L*dark>6L*n||100L*bright<40L*n||100L*bright>65L*n||100L*muted<20L*n||100L*muted>65L*n
        ||100L*red<10L*n||100L*red>32L*n||100L*gold<10L*n||100L*gold>30L*n
        ||100L*green<10L*n||100L*green>35L*n||100L*cyan<3L*n||100L*cyan>40L*n||100L*blue>20L*n)return false;
    int texture=0;
    for(int y=step;y<h-step;y+=step){FrameTools.checkpoint(y);for(int x=step;x<w-step;x+=step){
      int i=y*w+x,c=src[i],l=Quality.luma(c);if(l<=25||l>=240)continue;int gap=0;
      for(int j=0;j<4;j++)gap=Math.max(gap,Cartoon.distance(c,src[i+(j==0?-step:j==1?step:j==2?-step*w:step*w)]));
      if(gap>25)texture++;
    }}
    return 100L*texture>=35L*n;
 }
 static byte[] raster(int[]p,Panel ideal){return IdealCoolKnit.watercolorRaster(p,ideal);}
}
