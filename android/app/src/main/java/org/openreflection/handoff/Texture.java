package org.openreflection.handoff;

// Fixed frame coordinates keep the surface stationary across renders and crops.
final class Texture {
 static final String[] names={"Off","Paper","Washi","Canvas","Linen","Film Grain","Wood Grain","Crosshatch"};
 static final String[] info={"Keep the original surface.","Soft mottling and fine paper tooth.","Long irregular fibres on handmade paper.","A raised, alternating square weave.","Fine vertical threads with uneven horizontal slubs.","Fine monochrome speckles in midtones.","Curved grain with narrow growth rings.","Diagonal strokes that deepen in shadows."};
 static final int[] waves=new int[256];
 static {for(int i=0;i<256;i++)waves[i]=(int)Math.round(32*Math.sin(i*Math.PI/128));}
 static int hash(int x,int y){
  int v=x*0x1f1f1f1f+y*0x6c8e9cf5+0x37bcd151;
  v=(v^(v>>>16))*0x7feb352d;v=(v^(v>>>15))*0x846ca68b;
  return ((v^(v>>>16))&63)-32;
 }
 static int wave(int phase){return waves[phase&255];}
 static int field(int x,int y,int w,int h){
  int a=x/w,b=y/h,u=x%w,v=y%h;
  int top=hash(a,b)*(w-u)+hash(a+1,b)*u;
  int bottom=hash(a,b+1)*(w-u)+hash(a+1,b+1)*u;
  return (top*(h-v)+bottom*v)/(w*h);
 }
 static int relief(int kind,int x,int y,int l){
  switch(kind){
   case 1:return field(x,y,6,6)+field(x,y,24,24)/2+hash(x,y)/2;
   case 2:return field(x,y,17,2)+field(x+2*y,y,33,3)+field(x,y,8,11)/2;
   case 3:return ((((x/6)^(y/6))&1)==0?wave((x%6)*43):wave((y%6)*43))+hash(x,y)/4;
   case 4:return wave(x*64+field(x,y,8,80))+wave(y*31)/2+field(x,y,28,2);
   case 5:return hash(x,y)+hash(y+9,x)/2;
   case 6:
    int phase=y*13+wave(x/2+y/6)+field(x,y,95,42)*2;
    return wave(phase)+wave(phase*3)/2+field(x,y,36,2)/2;
   case 7:
    int a=((x+y)%9<2?-49:14),b=((x-y+2400)%9<2?-49:14);
    return a+b*(255-l)/255;
   default:return 0;
  }
 }
 static void apply(int[] p,Look v,int left,int top,int right,int bottom){
  if(v.texture<=0||v.texture>=names.length||v.textureAmount<=0)return;
  int w=FrameTools.width(p);
  for(int y=top;y<bottom;y++)for(int x=left;x<right;x++){
   int i=y*w+x,c=p[i],l=Quality.luma(c);
   int mask=Math.min(64,Math.min(l-12,244-l));
   if(mask<=0)continue;
   int delta=relief(v.texture,x,y,l)*v.textureAmount*mask/6400;
   if(delta!=0)p[i]=Ultra.rgb((c>>16&255)+delta,(c>>8&255)+delta,(c&255)+delta);
  }
 }
}
