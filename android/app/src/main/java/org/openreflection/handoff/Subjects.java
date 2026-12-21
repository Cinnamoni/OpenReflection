package org.openreflection.handoff;

// Profile-specific tone curves operate on the source before colour calibration.
final class Subjects {
 static int tone(Profile style,int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
  if(l==0||l==255)return c;
  int chroma=Cartoon.spread(r,g,b),mid=Math.min(l,255-l);
  int warm=Scene.ramp(r-b,55);
  switch(style){
   case GOLDEN_HOUR:
    return Ultra.rgb(r+mid*warm/1800,g+mid*warm/3500,b-mid*warm/2600);
   case WOODLAND:
    int leaf=Scene.ramp(g-b,52)*Scene.ramp(g-r+18,48)/100;
    return Ultra.rgb(r-mid*leaf/3000,g+mid*leaf/1400,b);
   case BLOSSOM:
    int petal=Scene.ramp(Math.min(r,b)-g,54);
    return Ultra.rgb(r+mid*petal/2100,g,b+mid*petal/1600);
   case BACKLIGHT:
    return Render.adjust(c,100,100,mid*Scene.ramp(160-l,100)/800);
   case CITY_LIGHTS:
    int light=Scene.ramp(chroma-18,70);
    return Render.adjust(c,100+light/7,100,mid*(light-35)/1100);
   case GRAPHIC_ART:
    return Render.adjust(c,100+Scene.ramp(chroma,80)/10,106,0);
   case CITY:
    return Render.adjust(c,86,114,l<85?mid/8:0);
   case SUNSET:
    return Render.adjust(Ultra.rgb(r+warm*mid/650,g+warm*mid/1800,b-warm*mid/1000),111,104,mid/22);
   case SEA:
    // A soft blue-to-turquoise mask. Leave warm sand, skin, foliage and
    // neutral foam alone. Fade near white so pale skies retain gradation.
    int water=Scene.ramp(b-r-9,56)*Scene.ramp(b-g+65,58)/100;
    water=water*Scene.ramp(248-l,58)/100;
    if(water==0)return c;
    int deep=Scene.ramp(130-l,95)*Scene.ramp(l,24)/100;
    int aqua=Scene.ramp(g-r-12,78)*Scene.ramp(76-b+g,65)/100;
    // Lift green in deep water for visible shadow detail. Reserve more
    // green for shallow water and give blue headroom-dependent gain.
    int red=r-r*mid/950;
    int green=g+(255-g)*(deep*6+aqua*8)/10000;
    int blue=b+(255-b)*(12+deep/10-aqua/12)/100;
    return Scene.blend(c,Ultra.rgb(red,green,blue),water);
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
  prepare(style,p,l,t,r,b,sharp,clarity,0);
 }
 static void prepare(Profile style,int[] p,int l,int t,int r,int b,int sharp,int clarity,int shadowCutoff){
  int w=FrameTools.width(p);
  for(int y=t;y<b;y++)for(int x=l;x<r;x++)p[y*w+x]=tone(style,p[y*w+x]);
  if(style==Profile.MACRO){sharp+=38;clarity+=20;}
  if(style==Profile.CITY||style==Profile.DOCUMENT){sharp+=24;clarity+=14;}
  if(style==Profile.WASH||style==Profile.SUNSET){sharp/=2;clarity/=2;}
  Quality.enhance(p,l,t,r,b,Math.min(150,sharp),Math.min(100,clarity),style==Profile.COMIC,shadowCutoff);
  if(style==Profile.KUWAHARA)Kuwahara.filter(p,l,t,r,b);
 }
}
