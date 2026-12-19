// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Blend parallel style targets at one source coordinate. No LUT chaining. */
final class AdaptiveColour {
 static void apply(int[] pixels,Panel[] styles){
  int w=FrameTools.width(pixels),h=pixels.length/w;
  int[] src=pixels.clone();
  int radius=Math.max(1,w/300);
  double[] weights=new double[6];
  for(int y=0;y<h;y++){
   FrameTools.checkpoint(y);
   for(int x=0;x<w;x++){
    int i=y*w+x,c=src[i];
    // Edge-aware local mean and variation. Never sample already corrected pixels.
    int red=0,green=0,blue=0,total=0,detail=0;
    for(int dy=-radius;dy<=radius;dy+=radius){
     if(y+dy<0||y+dy>=h)continue;
     for(int dx=-radius;dx<=radius;dx+=radius){
      if(x+dx<0||x+dx>=w)continue;
      int n=src[i+dy*w+dx],gate=Quality.gate(c,n,100);
      detail+=100-gate;
      red+=gate*(n>>16&255);green+=gate*(n>>8&255);blue+=gate*(n&255);total+=gate;
     }
    }
    pixels[i]=mix(styles,c,red/total,green/total,blue/total,detail/800.,weights);
   }
  }
 }
 static double smooth(double v){return SpectraLooks.ramp(v);}
 static int mix(Panel[] styles,int c,int r,int g,int b,double detail,double[] w){
  double y=(54*r+183*g+19*b)/256.,span=Cartoon.spread(r,g,b);
  double colour=smooth((span-6)/42.),light=smooth((y-125)/90.);
  double warm=smooth((r-g)/32.)*smooth((g-b+14)/25.)*smooth((y-55)/75.)*(1-smooth((span-95)/65.));
  double cool=smooth((Math.max(g,b)-r+6)/58.);
  double dark=1-smooth((y-22)/83.);
  w[0]=.62+detail;
  w[1]=3*warm;
  w[2]=2.3*colour*cool*(1-dark);
  w[3]=2.8*smooth((span-48)/85.)*(1-.85*warm)*(1-.8*cool)*(1-detail*.7);
  w[4]=2*light*colour*(1-smooth((span-42)/66.))*(1-warm)*(1-detail);
  w[5]=2.7*dark;
  double rr=0,gg=0,bb=0,sum=0;
  for(int j=0;j<6;j++)if(w[j]>0){
   int v=styles[j].mapped(c);
   rr+=w[j]*(v>>16&255);gg+=w[j]*(v>>8&255);bb+=w[j]*(v&255);sum+=w[j];
  }
  return Ultra.rgb((int)(rr/sum+.5),(int)(gg/sum+.5),(int)(bb/sum+.5));
 }
}
