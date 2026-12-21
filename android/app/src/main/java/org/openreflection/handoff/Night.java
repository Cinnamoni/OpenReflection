package org.openreflection.handoff;

// Cool illumination cues around almost neutral midtones. This is a colour
// heuristic, so small pale shapes and warm surfaces need no face detector.
final class Night {
 static int warm(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255;
  return Scene.ramp(r-b-3,24)*Scene.ramp(r-g+3,14)*Scene.ramp(g-b+16,16)/10000
      *Scene.ramp(172-r+b,55)/100;
 }
 static int avg(int[] sum,int stride,int l,int t,int r,int b){
  return (sum[b*stride+r]-sum[t*stride+r]-sum[b*stride+l]+sum[t*stride+l])/((r-l)*(b-t));
 }
 static void prepare(int[] p,int l,int t,int r,int b,int sharp,int clarity){
  prepare(p,l,t,r,b,sharp,clarity,0);
 }
 static void prepare(int[] p,int l,int t,int r,int b,int sharp,int clarity,int shadowCutoff){
  if(l>=r||t>=b)return;
  int w=FrameTools.width(p),stride=w+1,radius=Math.max(2,w/65);
  Quality.enhance(p,l,t,r,b,sharp,clarity/2,false,shadowCutoff);
  int[] src=p.clone(),sum=new int[stride*(b+1)];
  for(int y=t;y<b;y++){
   int row=0;
   for(int x=l;x<r;x++){
    row+=warm(src[y*w+x]);
    sum[(y+1)*stride+x+1]=sum[y*stride+x+1]+row;
   }
  }
  for(int y=t;y<b;y++)for(int x=l;x<r;x++){
   int i=y*w+x,c=src[i],v=Quality.luma(c);
   int red=c>>16&255,green=c>>8&255,blue=c&255;
   int chroma=Cartoon.spread(red,green,blue);
   if(v<18&&chroma<27){p[i]=0xff000000;continue;}
   int nearby=avg(sum,stride,Math.max(l,x-radius),Math.max(t,y-radius),
     Math.min(r,x+radius+1),Math.min(b,y+radius+1));
   int neutral=Scene.ramp(48-chroma,40);
   int skin=Math.max(warm(c),neutral*Scene.ramp(nearby-8,34)/100);
   // Light greys retain some neutrality even in monochrome illustrations.
   skin=Math.max(skin,neutral*Scene.ramp(v-98,72)*Scene.ramp(222-v,29)/16000);
   skin=skin*Scene.ramp(v-18,48)/100;
   int base=v*53/100;
   int cool=Ultra.rgb(base*43/100+(red-v)/4,base+(green-v)/4,
     base+Math.min(95,v*3/4)+(blue-v)/4);
   int grey=v*76/100;
   int subject=Ultra.rgb(grey+v/36,grey,grey-v/50);
   int out=Scene.blend(cool,subject,skin);
   // Pale surfaces, including eye whites, act as blue illumination cues.
   int pale=Scene.ramp(v-196,48)*Scene.ramp(68-chroma,48)/100;
   int moon=Ultra.rgb(v*48/100,v*72/100,v);
   out=Scene.blend(out,moon,pale);
   // Small specular glints stay white. Broad whites remain moonlit.
   if(v>239&&chroma<28&&x>l&&x+1<r&&y>t&&y+1<b){
    int horizontal=Math.max(Quality.luma(src[i-1]),Quality.luma(src[i+1]));
    int vertical=Math.max(Quality.luma(src[i-w]),Quality.luma(src[i+w]));
    if(Math.min(horizontal,vertical)<115)out=-1;
   }
   // Retain amber lights as contrasting accents.
   int glow=Scene.ramp(red-210,40)*Scene.ramp(red-blue-110,60)*Scene.ramp(green-85,90)/10000;
   p[i]=Scene.blend(out,c,glow);
  }
 }
}
