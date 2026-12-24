// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Precomputed parallel style blend; retain the base response at detailed edges. */
final class AdaptiveColour {
 static void apply(int[] pixels,Panel table){
  int w=FrameTools.width(pixels),h=pixels.length/w;
  int[] src=pixels.clone();
  int radius=Math.max(1,w/300);
  Panel parent=table.styles[0];
  RenderWorkers.rows(w,h,y->{
   for(int x=0;x<w;x++){
    int i=y*w+x,c=src[i],mapped=table.mapped(c);
    // Protect details only where neighbouring colours actually differ.
    // Four local probes replace the former nine-probe/six-LUT pixel loop.
    int edge=0;
    if(x>=radius)edge=Math.max(edge,100-Quality.gate(c,src[i-radius],100));
    if(x+radius<w)edge=Math.max(edge,100-Quality.gate(c,src[i+radius],100));
    if(y>=radius)edge=Math.max(edge,100-Quality.gate(c,src[i-radius*w],100));
    if(y+radius<h)edge=Math.max(edge,100-Quality.gate(c,src[i+radius*w],100));
    int mix=Math.min(72,edge*3/4);
    if(mix!=0){
     int base=table.spectraCoordinates()?parent.mapped(table.compensate(c)):table.compensate(parent.mapped(c));
     mapped=Ultra.rgb(blend(mapped>>16&255,base>>16&255,mix),
       blend(mapped>>8&255,base>>8&255,mix),blend(mapped&255,base&255,mix));
    }
    pixels[i]=mapped;
   }
  });
 }
 private static int blend(int a,int b,int weight){return (a*(100-weight)+b*weight+50)/100;}
 static double smooth(double v){return SpectraLooks.ramp(v);}
 static int mixNode(Panel[] styles,int i,int r,int g,int b,double[] w){
  double y=(54*r+183*g+19*b)/256.,span=Cartoon.spread(r,g,b);
  double colour=smooth((span-6)/42.),light=smooth((y-125)/90.);
  double warm=SpectraLooks.skinMask(r,g,b);
  double cool=smooth((Math.max(g,b)-r+6)/58.);
  double dark=1-smooth((y-22)/83.);
  w[0]=1.25; // Calibrated base remains the anchor across all scenes.
  w[1]=3.4*warm;
  w[2]=2.6*colour*cool*(1-dark)*(1-warm);
  w[3]=2.3*smooth((span-48)/85.)*(1-.9*warm)*(1-.65*cool);
  w[4]=1.9*light*colour*(1-smooth((span-42)/66.))*(1-warm);
  w[5]=2.8*dark;
  double rr=0,gg=0,bb=0,sum=0;
  for(int j=0;j<6;j++)if(w[j]>0){
   int v=styles[j].node(i);
   rr+=w[j]*(v>>16&255);gg+=w[j]*(v>>8&255);bb+=w[j]*(v&255);sum+=w[j];
  }
  return Ultra.rgb((int)(rr/sum+.5),(int)(gg/sum+.5),(int)(bb/sum+.5));
 }
}
