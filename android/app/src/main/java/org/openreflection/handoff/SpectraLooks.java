// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

final class SpectraLooks {
 static final String MY_FRAME="My Frame";
 static final int STANDARD_PLUS=15;
 static final String[] names={Skipper.NAME,"Portrait Soft","Landscape","Cel Colour","Pastel Wash","Night Glow","Adaptive","Reduced",
  "Amber Light","Leaf Green","Petal Pink","Shadow Detail","Neon Contrast","Poster Colour","Skin Natural",""};
 static final String[] hints={
  "Independent Skipper calibration.",
  "Gentle contrast and warm, natural skin tones.",
  "Clearer blues and greens with deeper landscape contrast.",
  "Bold reds, pinks and violets for illustrated artwork.",
  "Airy midtones and muted colour for watercolours.",
  "Open shadows and luminous colour for night scenes.",
  "Blend calibrated styles by colour and brightness; protect local detail.",
  "Map the active calibration to nearby mixes of up to three inks.",
  "Enrich gold and orange in warm midtones.",
  "Separate yellow greens from deep forest greens.",
  "Lift pinks and violets without boosting orange.",
  "Lift dark midtones while holding bright highlights.",
  "Strengthen bright colours above a deep black point.",
  "Intensify saturated fills and separate light from dark.",
  "Soften red and yellow casts while preserving skin detail.",
  ""};
 static String[] labels(){return names.clone();}
 static String label(int i,Panel[] slots){
  if(i==names.length||i==names.length+1||i==names.length+2)return "";
  if(i==names.length+4)return ""; // Retired slot
  if(i==names.length+5||i==names.length+6)return "";
  if(i==names.length+3)return "Imported";
  if(i==names.length+7)return MY_FRAME;
  if(i==names.length+8)return Skipper.NAME;
  if(i==names.length+9)return "Ideal";
  if(i==names.length+10)return "Skipper Refined";
  if(i==names.length+11)return Skipper.TONED_NAME;
  if(i==names.length+12)return Skipper.SMOOTH_NAME;
  return names[i];
 }
 static double ramp(double x){return x<=0?0:x>=1?1:x*x*(3-2*x);}
 // Retired Flutter IDs migrate to Skipper; never shift surviving IDs.
 static int slot(int id){
  if((id>=1&&id<=17)||id==32||id==33||id==34||id==36||id==37||id==38)return names.length+8;
  if(id==35)return names.length+3;
  if(id==39)return names.length+7;
  if(id==Skipper.IDEAL)return names.length+9;
  if(id==Skipper.REFINED)return names.length+10;
  if(id==Skipper.TONED)return names.length+11;
  if(id==Skipper.SMOOTH)return names.length+12;
  if(id==Skipper.ID)return names.length+8;
  if(id>=18&&id<17+names.length)return id-17;
  return -1;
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
 // Transform only the selected parent's calibrated RGB target. The source LUT
 // is never replaced with a separately modelled colour space. Feather colour
 // edits across hue and lightness, then compress chroma along a common axis.
 static int style(int id,int r,int g,int b){
  if(id==14)return natural(r,g,b); // Existing independent Skin Natural recipe.
  if(id==7)return Ultra.rgb(r,g,b); // Reduced projects the parent target later.
  if((r|g|b)==0||(r&g&b)==255)return Ultra.rgb(r,g,b);
  double y=(54*r+183*g+19*b)/256.,t=y/255.;
  double span=Cartoon.spread(r,g,b),chroma=ramp((span-5)/42.);
  double mid=4*t*(1-t),shadow=ramp(t/.12)*(1-ramp((t-.13)/.58));
  double light=ramp((t-.65)/.35),skin=skinMask(r,g,b);
  double blue=ramp((b-r-8)/70.)*ramp((b-g+27)/70.);
  double green=ramp((g-b-8)/65.)*ramp((g-r+20)/62.);
  double warm=ramp((Math.min(r,g)-b-8)/58.)*ramp((r-g+9)/42.);
  double violet=Prism.violetWeight(r,g,b)*(1-.85*skin);
  double vivid=ramp((span-22)/85.);
  double lift=0,gain=0,dr=0,dg=0,db=0;
  switch(id){
   case 1: // Portrait: lift facial shadows, soften strong skin chroma and pin highlights.
    lift=mid*(7+9*skin)+11*shadow*(.45+.55*skin);
    gain=-.045-.15*skin;break;
   case 2: // Landscape: clearer sky and foliage, restrained warm highlights.
    lift=mid*(13*(t-.48)+4*blue+3*green);
    gain=chroma*(.035+.22*blue+.17*green)*(1-.8*skin);break;
   case 3: // Cel artwork: vibrant flat fills, protected contour blacks and skin.
    lift=mid*(12*(t-.5)+5*violet)*(1-.75*skin);
    gain=chroma*(.12+.18*violet+.12*vivid)*(1-.85*skin);break;
   case 4: // Pastel watercolour: higher paper fraction, gentler chromatic contrast.
    lift=mid*(20-5*t)+8*shadow;
    gain=-.24-.06*vivid;break;
   case 5: // Night: recover dark colour without greying deep black or bright lights.
    lift=29*shadow+3*mid;
    gain=chroma*(.11+.12*shadow)*(1-.75*light);break;
   case 8: // Amber: warm light only, with skin and white protection.
    double gold=mid*warm*(1-.8*skin);
    lift=7*gold;gain=.08*chroma*warm;
    dr=8*gold;dg=3*gold;db=-12*gold;break;
   case 9: // Leaves: separate deep foliage from near-yellow illuminated leaves.
    double leaf=mid*green*(1-.9*skin);
    lift=leaf*(19*t-5)+3*shadow*green;
    gain=.21*chroma*green;
    dr=-3*leaf;dg=5*leaf;db=-3*leaf;break;
   case 10: // Petals: pinks, mauves, violets; leave scarlet and peach alone.
    lift=mid*violet*(12+5*(1-t));
    gain=.19*chroma*violet;
    break;
   case 11: // Backlight: lift lower midtones, roll off smoothly before paper white.
    lift=38*shadow+6*mid*(1-light);
    gain=.06*chroma*shadow;break;
   case 12: // Neon: keep dark backgrounds dark; vivid luminous signs.
    lift=mid*(15*vivid-9*(1-vivid)*(1-t));
    gain=.27*chroma*vivid;break;
   case 13: // Poster: punchier fills, strong silhouettes, controlled channel endpoints.
    lift=mid*24*(ramp((t-.22)/.58)-.5);
    gain=.24*chroma*vivid*(1-.55*skin);break;
   default:throw new IllegalArgumentException("Unknown derivative "+id);
  }
  // Keep calibrated near-neutrals on their original chromatic axis. Limit
  // saturation without clipping individual channels or rotating the hue.
  double l=Math.max(0,Math.min(255,y+lift));
  double chromatic=1+gain*mid;
  double x=chromatic*(r-y)+chroma*dr,z=chromatic*(g-y)+chroma*dg,w=chromatic*(b-y)+chroma*db;
  double offset=(54*x+183*z+19*w)/256.;
  x-=offset;z-=offset;w-=offset;
  // A bounded base-relative chroma scale retains hue and gradient separation.
  double lo=Math.min(x,Math.min(z,w)),hi=Math.max(x,Math.max(z,w));
  double k=Math.min(1,Math.min(lo<0?l/-lo:1,hi>0?(255-l)/hi:1));
  return Ultra.rgb((int)Math.round(l+k*x),(int)Math.round(l+k*z),(int)Math.round(l+k*w));
 }
 private static int channel(int c,double y,double gain,double lift,double mid){
  return Render.clip((int)Math.round(c+mid*(lift+(c-y)*gain)));
 }
}

