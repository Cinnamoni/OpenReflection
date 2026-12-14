package org.openreflection.handoff;

// Profile-specific tone curves operate on the source before colour calibration.
final class Subjects {
 static int tone(Profile style,int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
  if(l==0||l==255)return c;
  int chroma=Cartoon.spread(r,g,b),mid=Math.min(l,255-l);
  int warm=Scene.ramp(r-b,55),cool=Scene.ramp(b-r,55);
  switch(style){
   case CITY:
    return Render.adjust(c,86,114,l<85?mid/8:0);
   case SUNSET:
    return Render.adjust(Ultra.rgb(r+warm*mid/650,g+warm*mid/1800,b-warm*mid/1000),111,104,mid/22);
   case SEA:
    int water=Math.max(cool,Scene.ramp(g-r,60));
    return Render.adjust(Ultra.rgb(r-water*mid/1500,g+water*mid/1200,b+water*mid/800),105+water/7,105,0);
   case SNOW:
    int snow=Scene.ramp(l-105,100)*Scene.ramp(80-chroma,65)/100;
    return Render.adjust(c,100-snow/2,103,snow*mid/520);
   case MACRO:
    return Render.adjust(c,112,104,mid/24);
   case FOOD:
    return Render.adjust(Ultra.rgb(r+warm*mid/1000,g+mid/24,b),106+warm/9,103,mid/16);
   case WASH:
    return Scene.blend(Render.adjust(c,85,93,0),-1,mid/7);
   case COMIC:
    if(l<49&&chroma<45)return 0xff000000;
    return Render.adjust(c,133,126,0);
   case DOCUMENT:
    int paper=Render.clip(128+2*(l-146));
    if(chroma<26)return Ultra.rgb(paper,paper,paper);
    return Render.adjust(c,112,125,0);
   case ORCHID:
    return Orchid.tone(c);
   case NEON:
    int glow=Scene.ramp(chroma-22,95);
    return Render.adjust(c,108+glow/3,116,(glow-55)*mid/380);
   default:return c;
  }
 }
 static void prepare(Profile style,int[] p,int l,int t,int r,int b,int sharp,int clarity){
  int w=FrameTools.width(p);
  for(int y=t;y<b;y++)for(int x=l;x<r;x++)p[y*w+x]=tone(style,p[y*w+x]);
  if(style==Profile.MACRO){sharp+=38;clarity+=20;}
  if(style==Profile.CITY||style==Profile.DOCUMENT){sharp+=24;clarity+=14;}
  if(style==Profile.WASH||style==Profile.SUNSET){sharp/=2;clarity/=2;}
  Quality.enhance(p,l,t,r,b,Math.min(150,sharp),Math.min(100,clarity),style==Profile.COMIC);
  if(style==Profile.KUWAHARA)Kuwahara.filter(p,l,t,r,b);
 }
}
