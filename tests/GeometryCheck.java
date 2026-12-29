package org.openreflection.handoff;
import java.util.*;
class GeometryCheck {
 static void detailCheck(){
  int[] p=new int[120*160];
  for(int i=0;i<p.length;i++){
   int x=i%120;int l=x<50?40:x==50?75:x==51?165:200;
   p[i]=Ultra.rgb(l,l,l);
  }
  int[] original=p.clone();
  Quality.adaptive(p,0);assert Arrays.equals(p,original);
  Quality.adaptive(p,80);
  int q=120*80;
  assert (p[q+50]&255)<75&&(p[q+51]&255)>165;
  for(int c:p)assert (c&255)>=40&&(c&255)<=200;
  for(int i=0;i<p.length;i++)p[i]=0xffd4a184+(i%6)*65793;
  original=p.clone();Quality.adaptive(p,100);assert Arrays.equals(p,original);

  Look v=new Look();v.mode=Fingerprint.MODE;v.auto=false;
  v.adaptiveSharp=77;v.patternSize=23;v.smoothing=43;v.strength=80;
  Panel[] bank=OpenInk.tables(null);
  Look saved=new Look();Look.restore(saved,Look.encodeLook(v),bank);
  assert saved.adaptiveSharp==77&&saved.patternSize==23&&saved.smoothing==43&&saved.mode==43;
  Look.frameDefault(v,true);assert v.adaptiveSharp==0;
  Look.restore(saved,Look.encodeLook(v),bank);assert saved.adaptiveSharp==0;
 }
 static void ridges(){
  for(int size=4;size<=32;size++){
   Fingerprint f=Fingerprint.screen(size);
   int[] counts=new int[256];
   for(byte q:f.ranks)counts[q&255]++;
   int n=0;
   for(int i=0;i<counts.length;i++){
    n+=counts[i];
    assert Math.abs(n-(i+1)*f.ranks.length/256.)<=.51;
   }
   assert f.at(1,2)==f.at(f.width+1,f.height+2);
  }
  for(int[] ids:new int[][]{ExtraDither.colour,ExtraDither.mono})
   assert Serpentine.fromPicker(ids,ids.length+7)==Fingerprint.MODE;
  int[] src=new int[1920000];
  for(int i=0;i<src.length;i++)src[i]=Ultra.rgb(i%1200/5,i/8000,(i%1200/20%2)*120+70);
  Panel[] bank=OpenInk.tables(null);
  Look v=new Look();Look.frameDefault(v,true);v.auto=false;v.mode=Fingerprint.MODE;
  v.adaptiveSharp=65;v.selectTable(6);
  int[] expected=src.clone();Quality.adaptive(expected,65);Look.applyTable(expected,bank[6]);
  byte[] reference=ScreenTone.raster(expected,v.mode,100,false,16);
  byte[] wire=v.renderColor(src,bank,Studio.PAPER);
  assert Arrays.equals(reference,wire)&&wire.length==960000;
  for(int i=0;i<src.length;i++)assert src[i]==Photo.palette[Vision.ink(wire,i)];
  System.out.println("Adaptive sharpening, Fingerprint coverage, preset and full wire raster passed");
 }
 static void fractals(){
  int[] photo=new int[120*160];
  for(int i=0;i<photo.length;i++)photo[i]=i%120<60?0xff222222:0xffdddddd;
  byte[] miniature=Fractal.screen(photo,Fractal.MINIATURE,16);
  boolean[] seen=new boolean[256];
  for(int y=0;y<16;y++)for(int x=0;x<16;x++){
   int rank=miniature[y*120+x]&255;
   assert !seen[rank];seen[rank]=true;
   assert (rank<128)==(x<8);
  }
  byte[] adaptive=Fractal.screen(photo,Fractal.ADAPTIVE,16);
  assert !Arrays.equals(miniature,adaptive);
  // Edge at x=60 splits the parent at 48 into 8 and 4 pixel cells.
  boolean[] small=new boolean[16];
  for(int y=0;y<4;y++)for(int x=56;x<60;x++){
   int bucket=(adaptive[y*120+x]&255)/16;
   assert !small[bucket];small[bucket]=true;
  }
  Panel[] bank=OpenInk.tables(null);
  for(int mode:new int[]{Fractal.ADAPTIVE,Fractal.MINIATURE}){
   for(int[] ids:new int[][]{ExtraDither.colour,ExtraDither.mono})
    assert Serpentine.fromPicker(ids,ids.length+8+mode-Fractal.ADAPTIVE)==mode;
   for(int size=4;size<=32;size++){
    byte[] a=Fractal.screen(photo,mode,size);
    assert Arrays.equals(a,Fractal.screen(photo,mode,size));
   }
   int[] flat=new int[120*160];Arrays.fill(flat,0xff808080);
   byte[] off=ScreenTone.raster(flat.clone(),mode,0,true,16);
   for(byte b:off)assert b==off[0];
   byte[] on=ScreenTone.raster(flat,mode,100,true,16);
   assert !Arrays.equals(on,off);
   for(byte b:on)assert (b&0xee)==0;
   Look v=new Look();Look.frameDefault(v,true);v.auto=false;v.mode=mode;
   v.patternSize=23;v.selectTable(6);
   Look saved=new Look();Look.restore(saved,Look.encodeLook(v),bank);
   assert saved.mode==mode&&saved.patternSize==23&&saved.geometric();
   int[] full=new int[1200*1600];
   for(int i=0;i<full.length;i++)full[i]=Ultra.rgb(i%1200/5,i/8000,i%256);
   int[] ref=full.clone();Look.applyTable(ref,bank[6]);
   byte[] wire=v.renderColor(full,bank,Studio.PAPER);
   assert Arrays.equals(wire,ScreenTone.raster(ref,mode,100,false,23));
   assert wire.length==960000;
   boolean[] inks=new boolean[6];
   for(int i=0;i<full.length;i++){
    int ink=Vision.ink(wire,i);inks[ink]=true;
    assert full[i]==Photo.palette[ink];
   }
   for(boolean used:inks)assert used;
  }
  System.out.println("Fractal masks, edge subdivision, saved looks, strength, calibration and six inks passed");
 }
 // Reconstruct only the two unchanged legacy masks on the same JVM.
 // This is byte-exact without pinning transcendental rounding to one JDK.
 static int[] previousGeometry(int mode,int size){
  int h=mode==35?2*(int)Math.round(size*Math.sqrt(3)/2):size,n=size*h;
  double[] scores=new double[n];Integer[] order=new Integer[n];int[] ranks=new int[n];
  for(int i=0;i<n;i++){
   order[i]=i;
   double x=(i%size+.5)/size-.5,y=(i/size+.5)/h-.5;
   if(mode==35){
    x=Math.abs(x);y=Math.abs(y);
    scores[i]=Math.min(Math.max(x,.5*x+1.5*y),Math.max(.5-x,.5*(.5-x)+1.5*(.5-y)));
   }else{
    double r=Math.hypot(x,y),a=Math.abs(Math.IEEEremainder(Math.atan2(x,-y),2*Math.PI/5));
    scores[i]=r*(Math.cos(a)+Math.sin(a)*Math.tan(2*Math.PI/5));
   }
  }
  Arrays.sort(order,(a,b)->Double.compare(scores[a],scores[b]));
  for(int i=0;i<n;i++)ranks[order[i]]=(2*i+1)*128/n;
  return ranks;
 }
 static int gcd(int a,int b){return b==0?a:gcd(b,a%b);}
 static void blossoms(){
  for(int size=4;size<=32;size++){
   for(int legacy:new int[]{35,36})
    assert Arrays.equals(new Geometry(legacy,size).tile,previousGeometry(legacy,size)):
     "Existing Honeycomb and Star masks must remain byte-exact";
   Geometry g=new Geometry(37,size);
   assert g.w==size&&g.h==2*(int)Math.round(size*Math.sqrt(3)/2);
   assert Arrays.equals(g.tile,new Geometry(37,size).tile);
   double hh=.5*g.h/g.w;
   for(int i=0;i<=32;i++){
    double x=i/32.-.5,y=(i/32.-.5)*2*hh;
    assert Math.abs(Geometry.blossomScreen(-.5,y,hh)-Geometry.blossomScreen(.5,y,hh))<1e-10;
    assert Math.abs(Geometry.blossomScreen(x,-hh,hh)-Geometry.blossomScreen(x,hh,hh))<1e-10;
   }
   for(int i=0;i<=256;i++){
    int covered=0;for(int rank:g.tile)if(rank<i)covered++;
    assert Math.abs(covered-i*g.tile.length/256.)<=.51:
     "Every threshold must keep its ordered ink coverage";
   }
  }
  // Five separated petal centres, inner relief and a cleft at each tip.
  assert Geometry.blossom(0,0,0)>=1.19;
  for(int k=0;k<5;k++){
   double angle=k*2*Math.PI/5,gap=angle+Math.PI/5;
   assert Geometry.blossom(.225*Math.sin(angle),-.225*Math.cos(angle),0)<.01;
   assert Geometry.blossom(.225*Math.sin(gap),-.225*Math.cos(gap),0)>.8;
  }
  assert Geometry.blossom(0,-.445,0)>Geometry.blossom(.055,-.4,0)+.15;
  // Use a whole common period of the square and staggered screens.
  // Compare the actual raster, not just the different raw threshold IDs.
  for(int size:new int[]{16,24,32})for(int strength:new int[]{100,50}){
   Geometry star=new Geometry(36,size),sakura=new Geometry(37,size);
   int height=star.h*sakura.h/gcd(star.h,sakura.h),n=size*height;
   double average=0,delta=0;
   for(int l:new int[]{48,80,112,128,144,176,208}){
    int[] a=new int[300*400],b=a.clone();
    Arrays.fill(a,Ultra.rgb(l,l,l));Arrays.fill(b,Ultra.rgb(l,l,l));
    ScreenTone.raster(a,36,strength,true,size);
    ScreenTone.raster(b,37,strength,true,size);
    int different=0,blackA=0,blackB=0;
    for(int y=0;y<height;y++)for(int x=0;x<size;x++){
     int i=y*300+x;
     if(a[i]!=b[i])different++;
     if(a[i]==Photo.palette[0])blackA++;
     if(b[i]==Photo.palette[0])blackB++;
    }
    average+=100.*different/n/7;
    delta=Math.max(delta,100.*Math.abs(blackA-blackB)/n);
   }
   assert average>(strength==100?35:20):
    "Sakura must remain visibly distinct from Star at practical sizes";
   assert delta<.5:"The different layout must not change neutral tone coverage";
   System.out.printf("Sakura %d px, strength %d: %.2f%% different, max %.3f percentage-point coverage change%n",
    size,strength,average,delta);
  }
  // Keep the offline Help comparison tied to the actual native masks.
  // These rows are the 16 x 16 / 16 x 28 periods of the neutral RGB 176
  // fixture in _HelpPatternSample, at size 16 and Strength 100%.
  int[][] helpPatternRows={
   {0x0000,0x0180,0x0180,0x0180,0x0380,0xffff,0x3ffc,0x1ff8,
    0x0ff0,0x07e0,0x07e0,0x0e70,0x0c30,0x0810,0x0000,0x0000},
   {0x781e,0xfc3f,0xf81f,0xc003,0xc003,0x8001,0x0000,0x0000,
    0x0180,0x03c0,0x03c0,0x1db8,0x3ffc,0x1e78,0x0c30,0x07e0,
    0x0ff0,0x0e70,0x0e70,0x0000,0x0000,0x0000,0x0000,0x700e,
    0x700e,0xf00f,0xe007,0x300c}
  };
  for(int k=0;k<2;k++){
   int[] proof=new int[300*400];Arrays.fill(proof,Ultra.rgb(176,176,176));
   ScreenTone.raster(proof,36+k,100,true,16);
   for(int y=0;y<112;y++)for(int x=0;x<48;x++){
    boolean black=(helpPatternRows[k][y%helpPatternRows[k].length]&(1<<(15-x%16)))!=0;
    assert proof[y*300+x]==(black?Photo.palette[0]:0xffffffff):
     "Help illustration must be the exact native screen fixture";
   }
  }
  // Check all six pigment allocations on uniform chromatic and neutral
  // targets. The only change is spatial placement, not the pigment mix.
  int[] colors={0xffaa7755,0xff3066bb,0xff65a05c,0xfff5c983,0xffa0a0a0,0xff76274c};
  int size=16;Geometry star=new Geometry(36,size),sakura=new Geometry(37,size);
  int height=star.h*sakura.h/gcd(star.h,sakura.h),n=size*height;
  for(int color:colors){
   int[] a=new int[120*160],b=a.clone(),countsA=new int[6],countsB=new int[6];
   Arrays.fill(a,color);Arrays.fill(b,color);
   byte[] first=ScreenTone.raster(a,36,100,false,size),second=ScreenTone.raster(b,37,100,false,size);
   for(int y=0;y<height;y++)for(int x=0;x<size;x++){
    int i=y*120+x;countsA[Vision.ink(first,i)]++;countsB[Vision.ink(second,i)]++;
   }
   for(int k=0;k<6;k++)assert Math.abs(countsA[k]-countsB[k])*100.<n:
    "Keep the calibrated pigment distribution";
  }
  Panel[] bank=OpenInk.tables(null);
  Look v=new Look();Look.frameDefault(v,true);
  v.selectEditorProfile(Profile.STANDARD.ordinal()+1,4);
  assert !v.auto&&v.mode==37&&v.geometric();
  assert Serpentine.fromPicker(ExtraDither.colour,3)==36;
  assert Serpentine.fromPicker(ExtraDither.mono,2)==36;
  assert Serpentine.fromPicker(ExtraDither.mono,3)==37;
  v.patternSize=24;v.selectTable(6);v.strength=100;
  Look saved=new Look();Look.restore(saved,Look.encodeLook(v),bank);
  assert saved.mode==37&&saved.patternSize==24&&saved.geometric()&&saved.strength==100;
  int[] source=new int[1200*1600];
  for(int i=0;i<source.length;i++)source[i]=Ultra.rgb(i%1200/5,i/8000,i%256);
  int[] reference=source.clone();Look.applyTable(reference,bank[6]);
  byte[] wire=v.renderColor(source,bank,Studio.PAPER);
  assert Arrays.equals(wire,ScreenTone.raster(reference,37,100,false,24));
  assert wire.length==960000;
  for(int i=0;i<source.length;i++)assert source[i]==Photo.palette[Vision.ink(wire,i)];
  System.out.println("Sakura five-petal morphology, repeat seams, stable IDs, full calibrated wire, and unchanged Star/Honeycomb passed");
 }
 public static void main(String[] args)throws Exception{
  detailCheck();ridges();fractals();blossoms();
  Set<Integer> hashes=new HashSet<>();
  Panel[] maps={OnceCheck.sentinel()};
  for(int mode=35;mode<=37;mode++){
   Look v=new Look();v.auto=false;v.mode=mode;
   for(int size=4;size<=32;size++){
    Geometry g=new Geometry(mode,size);
    for(int q=0;q<=256;q+=16){
     int count=0;
     for(int a:g.tile)if(a<q)count++;
     assert Math.abs(count-q*g.tile.length/256.)<=.51;
    }
    v.patternSize=size;v.texture=size%2;
    Look saved=new Look();Look.restore(saved,Look.encodeLook(v),maps);
    assert saved.patternSize==size&&saved.texture==v.texture&&saved.mode==mode;
   }
   v.patternSize=20;
   int[] p=new int[19200];Arrays.fill(p,0xff888888);
   assert hashes.add(Arrays.hashCode(v.renderColor(p,maps,Studio.PAPER)));
   v.selectTable(0);
   for(byte n:OnceCheck.run(v,maps,false))assert n==0;
   v.profile=Profile.MANGA;
   Arrays.fill(p,0xffbb7744);
   for(byte n:v.renderColor(p,maps,Studio.PAPER))assert (n&0xee)==0;
   System.out.println(Geometry.names[mode-35]+" coverage, presets, calibration and monochrome passed");
  }
 }
}
