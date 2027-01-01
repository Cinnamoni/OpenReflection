// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Local silver/blue-violet pigment coverage for cool, mid-key illustrations.
 * Preserve the parent at material boundaries, bright highlights and dark whites. */
final class IdealCoolVioletTextileCoverage {
 private IdealCoolVioletTextileCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=10*n&&100L*s.dark<=40*n&&100L*s.bright>=15*n&&100L*s.bright<=45*n
    &&100L*s.muted>=35*n&&100L*s.muted<=75*n&&100L*s.blue>=30*n&&100L*s.blue<=75*n
    &&100L*s.violet>=25*n&&100L*s.violet<=70*n&&100L*s.cool>=15*n
    &&100L*s.skin<=12*n&&100L*s.gold<=5*n&&100L*s.green<=8*n;
 }
 static boolean material(int c){
  int l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
  return l>15&&l<155&&b-r>=3&&Cartoon.spread(r,g,b)<=65;
 }
 static byte[] mask(int[]p,byte[]base,byte[]donor){
  int w=FrameTools.width(p),h=p.length/w,s=w+1;int[]non=new int[s*(h+1)];
  // Exact 5x5 material interior, using a summed-area mask.
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int row=0;
   for(int x=0;x<w;x++){if(!material(p[y*w+x]))row++;non[(y+1)*s+x+1]=non[y*s+x+1]+row;}
  }
  byte[]a=base.clone();
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int y0=Math.max(0,y-2),y1=Math.min(h,y+3);
   for(int x=0;x<w;x++){int x0=Math.max(0,x-2),x1=Math.min(w,x+3);
    if(non[y1*s+x1]-non[y0*s+x1]-non[y1*s+x0]+non[y0*s+x0]!=0)continue;
    int i=y*w+x,old=Vision.ink(base,i),now=Vision.ink(donor,i);
    int c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255;
    if(l<92&&now==1&&old!=1){
     // Avoid bright paper specks in the shadow shoulder. A truly blue
     // source should not recover an opposing red dot from the parent.
     now=l>45&&b-r>16&&b-g>10&&old==3?4:old;
    }
    IdealMoonlitCoverage.put(a,i,now);
   }
  }
  return a;
 }
 static byte[] choose(int[]p,byte[]base){
  byte[]donor=IdealMixedInk.rasterSilverIce(p.clone()),a=mask(p,base,donor);
  return IdealBrightCelShadowCoverage.proof(p,base,a)&&IdealBrightCelShadowCoverage.improves(p,base,a)?a:base;
 }
}
