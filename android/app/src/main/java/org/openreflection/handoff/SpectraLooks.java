// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

final class SpectraLooks {
 static final String MY_FRAME="My Frame";
 static final int STANDARD_PLUS=15;
 static final String[] names={"Standard","Portrait Soft","Landscape","Cel Colour","Pastel Wash","Night Glow","Adaptive","Reduced",
  "Amber Light","Leaf Green","Petal Pink","Shadow Detail","Neon Contrast","Poster Colour","Skin Natural","Standard+"};
 static final String[] hints={
  "Original Prism 6 rendering with rich reds and deep shadows.",
  "Gentle contrast and warm, natural skin tones.",
  "Clearer blues and greens with deeper landscape contrast.",
  "Bold reds, pinks and violets for illustrated artwork.",
  "Airy midtones and muted colour for watercolours.",
  "Open shadows and luminous colour for night scenes.",
  "Blend six looks using local colour, brightness and detail.",
  "Map Standard colours to nearby mixes of up to three inks.",
  "Enrich gold and orange in warm midtones.",
  "Separate yellow greens from deep forest greens.",
  "Lift pinks and violets without boosting orange.",
  "Lift dark midtones while holding bright highlights.",
  "Strengthen bright colours above a deep black point.",
  "Intensify saturated fills and separate light from dark.",
  "Soften red and yellow casts while preserving skin detail.",
  "Open up shadows, retain dark colours and smooth gradients."};
 static String[] labels(){return names.clone();}
 static String label(int i,Panel[] slots){
  if(i==names.length)return "Official";
  if(i==names.length+1)return "Enhanced Official";
  if(i==names.length+2)return Dke133.NAME;
  if(i==names.length+4)return ""; // Retired slot
  if(i==names.length+5)return CommunityPalettes.PAINTER_NAME;
  if(i==names.length+6)return CommunityPalettes.ESP32_NAME;
  if(i==names.length+3)return "Imported";
  if(i==names.length+7)return MY_FRAME;
  return names[i];
 }
 static double ramp(double x){return x<=0?0:x>=1?1:x*x*(3-2*x);}
 // Flutter IDs 2..15 and 17 are retired. Keep Official at 16.
 static int slot(int id){
  if(id==16)return names.length;
  if(id==33)return names.length+1;
  if(id==34)return names.length+2;
  if(id==35)return names.length+3;
  if(id==36)return 0; // Restore old projects with Standard
  if(id==37)return names.length+5;
  if(id==39)return names.length+7;
  if(id==38)return names.length+6;
  if(id>=18&&id<17+names.length)return id-17;
  return id>0&&id<=17?0:-1;
 }
 // Feather across pink, peach and brown hues and reject saturated primaries.
 static double skinMask(int r,int g,int b){
  return ramp((r-g-2)/18.)*ramp((r-b-4)/22.)*ramp((g-b+22)/20.)
      *ramp((66-g+b)/29.)*ramp((112-r+g)/48.)*ramp(b/21.);
 }
 private static int natural(int r,int g,int b){
  double mask=skinMask(r,g,b);
  if(mask==0)return Ultra.rgb(r,g,b);
  double y=(54*r+183*g+19*b)/256.;
  double lift=y*(.08-.02*ramp((y-50)/65.))*(1-ramp((y-150)/80.))
      -.07*Math.max(0,y-195);
  // Reduce excess red and yellow relative to neighbouring channels.
  double red=.08*(r-g),yellow=.05*Math.max(0,g-b);
  return Ultra.rgb(channel(r,y,-.04,lift-red,mask),channel(g,y,-.04,lift,mask),
      channel(b,y,-.04,lift+yellow,mask));
 }
 static int style(int id,int r,int g,int b){
  if(id==14)return natural(r,g,b);
  if(id==7)return Ultra.rgb(r,g,b);
  double y=(54*r+183*g+19*b)/256.,t=y/255.,mid=4*t*(1-t);
  double skin=ramp((r-g)/38.)*ramp((g-b+14)/25.)*ramp((y-55)/80.);
  double gain=0,lift=0;
  switch(id){
   case 1: lift=11+6*skin;gain=-.09-.09*skin;break;
   case 2:
    double cool=ramp((Math.max(g,b)-r+4)/52.);
    lift=26*(t-.5)+5*cool;gain=.07+.32*cool;break;
   case 3:
    double pink=ramp((Math.max(r,b)-g)/65.);
    gain=(.16+.33*pink)*(1-.85*skin);lift=17*(t-.45)+6*pink;break;
   case 4: lift=27-10*t;gain=-.30;break;
   case 5:
    double shadow=1-ramp(t/.68);
    lift=45*shadow-4;gain=.22*ramp(Cartoon.spread(r,g,b)/65.);break;
   case 8: // Warm light, with a softer response on skin.
    double sun=ramp((r-b)/65.)*ramp((g-b)/50.)*(1-.55*skin);
    return Ultra.rgb(channel(r,y,.09,16*sun,mid),channel(g,y,.09,6*sun,mid),channel(b,y,.09,-11*sun,mid));
   case 9:
    double leaf=ramp((g-r+14)/52.)*ramp((g-b)/42.);
    gain=.05+.26*leaf;lift=leaf*(32*t-7);break;
   case 10:
    double petal=ramp((Math.min(r,b)-g)/48.)*(1-skin);
    gain=.05+.20*petal;lift=petal*(20-10*t);break;
   case 11:
    lift=40*(1-ramp((t-.12)/.63))-6*ramp((t-.62)/.36);
    gain=.12*(1-t);break;
   case 12:
    double glow=ramp((Cartoon.spread(r,g,b)-18)/80.);
    gain=.35*glow;lift=18*glow-10*(1-ramp(t/.50));break;
   case 13:
    gain=.29*ramp(Cartoon.spread(r,g,b)/42.);
    lift=32*(ramp((t-.26)/.48)-.5);break;
   default:throw new IllegalArgumentException();
  }
  return Ultra.rgb(channel(r,y,gain,lift,mid),channel(g,y,gain,lift,mid),channel(b,y,gain,lift,mid));
 }
 private static int channel(int c,double y,double gain,double lift,double mid){
  return Render.clip((int)Math.round(c+mid*(lift+(c-y)*gain)));
 }
}
