package org.openreflection.handoff;

// Each row weights the same input coordinate in Balanced, Chroma and Silk.
// Only RGB targets change; ink selection and error feedback stay with the base.
final class SpectraLooks {
 static final int FIRST=6;
 static final String[] names={"Chrome 6","Velvet 6","Shadow 6","Porcelain 6",
                              "Sakura 6","Amethyst 6","Lagoon 6","Ember 6"};
 static final String[] hints={
   "Punchy primaries and crisp midtone contrast.",
   "Dense shadows and restrained, film-like highlights.",
   "Opens dark detail while keeping black ink anchored.",
   "Luminous midtones with soft, restrained colour.",
   "Clear blush pinks and luminous pastel shading.",
   "Deep violets, lilac and hot magenta with cyan protection.",
   "Clear turquoise water, green foliage and deep sky blues.",
   "Intense golden highlights, copper and sunset reds."};
 static final int[][] weights={{50,30,20},{68,20,12},{65,10,25},{35,15,50},
                               {25,15,60},{30,20,50},{25,55,20},{45,40,15}};
 static String[] labels(){
  String[] all=new String[FIRST+names.length+1];
  all[all.length-1]="OpenInk 3";
  System.arraycopy(new String[]{"Spectra 6","Chroma 6","Silk 6","Dawn 6","Soft Anime","Vivid 6"},0,all,0,FIRST);
  System.arraycopy(names,0,all,FIRST,names.length);return all;
 }
 static String label(int i,Panel[] slots){
  String name=labels()[i];
  return i>=FIRST&&slots[0]==null?name+" · Dawn":name;
 }
 static double ramp(double x){return x<=0?0:x>=1?1:x*x*(3-2*x);}
 static int tune(int style,int sr,int sg,int sb,double r,double g,double b){
  double y=(54*r+183*g+19*b)/256.;
  double l=(54*sr+183*sg+19*sb)/65280.;
  double mid=4*l*(1-l);
  int spread=Cartoon.spread(sr,sg,sb);
  double chroma=ramp((spread-5)/38.);
  double light=0,sat=1,dr=0,dg=0,db=0;
  switch(style){
   case 0:
    sat=1+.48*chroma;light=mid*(l-.46)*67;break;
   case 1:
    sat=1+.18*chroma;light=mid*(48*(l-.5)-16);break;
   case 2:
    light=mid*(1-l)*66;sat=1+.14*chroma;break;
   case 3:
    light=mid*(31-20*l);sat=.77;break;
   case 4:{
    double pink=ramp((sr-sg+5)/62.)*ramp((sb-sg+26)/62.)*chroma;
    light=mid*(9+18*pink);sat=.90+pink*.42;
    dr=21*pink;dg=-9*pink;db=5*pink;break;
   }
   case 5:{
    double violet=ramp((sb-sg-5)/60.)*ramp((sr-sg+20)/40.)*ramp((sr-20)/65.);
    double lavender=violet*ramp((sb-sr)/80.);
    sat=1+violet*.46;light=mid*(3+9*violet);
    dr=violet*16+lavender*29;dg=-13*violet;db=violet*5-lavender*9;break;
   }
   case 6:{
    double cool=ramp((Math.max(sg,sb)-sr-6)/62.)*chroma;
    sat=1+.40*cool;light=mid*(4+9*cool);
    dr=-18*cool;dg=10*cool;db=17*cool;break;
   }
   case 7:{
    double warm=ramp((sr-sb-4)/78.)*ramp((sr-sg+30)/55.)*chroma;
    sat=1+.40*warm;light=mid*(4+9*warm);
    dr=24*warm;dg=6*warm;db=-19*warm;break;
   }
   default:throw new IllegalArgumentException();
  }
  // Preserve the tone curve on greys but suppress coloured noise near neutral.
  double neutral=ramp(spread/14.);
  double lum=Math.max(0,Math.min(255,y+light));
  dr=((r-y)*sat+dr)*neutral;dg=((g-y)*sat+dg)*neutral;db=((b-y)*sat+db)*neutral;
  // Scale all deviations together to keep hue through the gamut boundary.
  double high=Math.max(dr,Math.max(dg,db)),low=Math.min(dr,Math.min(dg,db));
  double k=1;
  if(high>255-lum)k=(255-lum)/high;
  if(low< -lum)k=Math.min(k,-lum/low);
  return Ultra.rgb((int)Math.round(lum+k*dr),(int)Math.round(lum+k*dg),(int)Math.round(lum+k*db));
 }
}
