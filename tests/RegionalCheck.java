package org.openreflection.handoff;
import java.util.*;
public class RegionalCheck {
 static void gradients(){
  int w=120;
  int[] src=new int[w*160],dst=src.clone();
  for(int i=0;i<src.length;i++)src[i]=i%w<60?0xff404040:0xff40b090;
  RegionalDetail.gradients(src,dst,w);
  assert Arrays.equals(src,dst):"crossed a colour boundary";
  int mid=w*40+20;
  src[mid]=0xff545454;
  RegionalDetail.gradients(src,dst,w);
  assert (dst[mid]&255)>64&&(dst[mid]&255)<84;
  src[2]=0xff545454;
  RegionalDetail.gradients(src,dst,w);
  assert dst[0]!=src[0]&&dst[mid+3]==src[mid+3]&&dst[mid+2*w+1]==src[mid+2*w+1];
  for(int i=0;i<src.length;i++)src[i]=Ultra.rgb(60+i%w,100+i%w+(i%2)*12,150);
  RegionalDetail.gradients(src,dst,w);
  long before=0,after=0;
  for(int i=1;i<src.length;i++)if(i%w!=0){
   before+=RegionalDetail.gap(src[i-1],src[i]);after+=RegionalDetail.gap(dst[i-1],dst[i]);
  }
  assert after<before/2;
  Panel[] tables=OpenInk.tables(null);
  for(boolean mono:new boolean[]{false,true}){
   int[] modes=mono?ExtraDither.mono:ExtraDither.colour;
   assert Serpentine.fromPicker(modes,modes.length+10)==Look.GRADIENTS;
   Look v=new Look();Look.frameDefault(v,true);v.auto=false;v.mode=Look.GRADIENTS;
   v.profile=mono?Profile.MANGA:Profile.STANDARD;
   int[] pixels=src.clone();
   byte[] raw=v.renderColor(pixels,tables,Studio.PAPER);
   for(int i=0;i<pixels.length;i++){
    int ink=Vision.ink(raw,i);
    assert (!mono||ink<2)&&pixels[i]==Photo.palette[ink];
   }
   assert Arrays.equals(raw,v.renderColor(src.clone(),tables,Studio.PAPER));
   v.mode=Look.REGIONAL;
   assert !Arrays.equals(raw,v.renderColor(src.clone(),tables,Studio.PAPER));
  }
 }
 // Long alternating stripes produce large differences in the number of
 // white pixels in adjacent 32-pixel column segments.
 static void skyStreaks(){
  Look v=new Look();Look.frameDefault(v,true);v.auto=false;v.mode=Look.REGIONAL;
  for(int c:new int[]{0xff99bed2,0xffaed3e2,0xffb8dbe4,0xffc1e1e7}){
   int[] sky=new int[300*400];Arrays.fill(sky,c);
   byte[] raw=v.renderColor(sky.clone(),OpenInk.tables(null),Studio.PAPER);
   assert Arrays.equals(raw,v.renderColor(sky,OpenInk.tables(null),Studio.PAPER));
   int squared=0,segments=0;
   for(int y=8;y<392;y+=32)for(int x=8;x<292;x++){
    int delta=0;
    for(int t=0;t<32;t++){
     int k=(y+t)*300+x;
     if(Vision.ink(raw,k)==1)delta++;
     if(Vision.ink(raw,k+1)==1)delta--;
    }
    squared+=delta*delta;segments++;
   }
   assert squared<36*segments:Integer.toHexString(c);
  }
 }
 static void shadowSwitch(){
  assert Regional.DEFAULT_CUTOFF==64;
  for(int w:new int[]{120,600}){
   int[] src=new int[w*w/3*4];
   for(int i=0;i<src.length;i++){
    int l=(i*13+i/w*7)&63;
    src[i]=i%3==0?Ultra.rgb(l,63-l,l/2):Ultra.rgb(l,l,l);
   }
   for(int power:new int[]{50,100}){
    int[] direct=src.clone(),hybrid=src.clone();
    byte[] expected=Render.raster(direct,1,power,0,true);
    byte[] actual=Regional.calibrated(hybrid,power,70,true,true,false,64,true);
    assert Arrays.equals(expected,actual)&&Arrays.equals(direct,hybrid);
    assert Arrays.equals(expected,Regional.calibrated(src.clone(),power,100,true,false,false,64,false));
    assert Arrays.equals(expected,Regional.calibrated(src.clone(),power,-1,false,true,false,64,true));
    assert !Arrays.equals(expected,Render.raster(src.clone(),1,power,70,true)):"fixture must distinguish damping";
   }
  }
  for(int value:new int[]{0,1,32,63,64,65}){
   int[] src=new int[120*160];
   Arrays.fill(src,Ultra.rgb(value,value,value));
   byte[] actual=Regional.calibrated(src.clone(),100,0,false,false,false);
   byte[] floyd=Render.raster(src.clone(),1,100,0,true);
   if(value<64)assert Arrays.equals(actual,floyd);
   else{
    assert Arrays.equals(actual,Regional.calibrated(src.clone(),100,0,false,false,false,16,false));
    assert !Arrays.equals(actual,floyd);
   }
   if(value==0)for(byte b:actual)assert b==0;
   assert Arrays.equals(floyd,Regional.calibrated(src.clone(),100,0,false,false,false,80,false));
  }
  int[] mixed=new int[120*160];
  for(int i=0;i<mixed.length;i++)mixed[i]=i%120<59?0xff000000:0xffb395dd;
  byte[] packed=Regional.calibrated(mixed,100,70,true,false,false);
  for(int i=0;i<mixed.length;i++){
   int ink=Vision.ink(packed,i);
   assert mixed[i]==Photo.palette[ink];
   if(i%120<59)assert ink==0;
  }
 }
 // The preparation passes must retain dark pixels even when sharpening is high,
 // and still sharpen the same edge pattern in the brighter portion of the image.
 static void shadowSharpening(){
  int w=120,h=160;
  int[] src=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int l=(y<h/2?0:100)+15+Math.min(40,x%20*5);
   src[y*w+x]=Ultra.rgb(l,l,l);
  }
  int[] fine=src.clone(),directional=src.clone();
  Quality.enhance(fine,0,0,w,h,100,0,false,64);
  Quality.adaptive(directional,100,64);
  boolean fineChanged=false,directionalChanged=false;
  for(int i=0;i<src.length;i++){
   if(Quality.luma(src[i])<64){
    assert fine[i]==src[i]:"shadow fine sharpening";
    assert directional[i]==src[i]:"shadow directional sharpening";
   }else{
    fineChanged|=fine[i]!=src[i];
    directionalChanged|=directional[i]!=src[i];
   }
  }
  assert fineChanged&&directionalChanged:"bright sharpening must remain active";
  Look v=new Look();Look.frameDefault(v,false);v.auto=false;v.mode=Look.REGIONAL;v.shadowCutoff=80;
  assert v.sharpeningCutoff()==80;
  v.mode=Look.GRADIENTS;assert v.sharpeningCutoff()==0;
  v.mode=Look.ORDERED;assert v.sharpeningCutoff()==0;
  v.mode=Look.REGIONAL;v.profile=Profile.MANGA;
  int[] dark=Arrays.copyOf(src,w*h);for(int i=0;i<dark.length;i++)dark[i]=src[i%(w*h/2)];
  v.finishControls(1,true);
  byte[] enabled=Regional.editor(dark.clone(),v,false);
  v.finishControls(0,false);
  assert Arrays.equals(enabled,Regional.editor(dark.clone(),v,false)):"mono shadows must ignore damping and sharpening";
 }
 static void grayRamps(){
  int[] a=new int[300*400];
  for(int i=0;i<a.length;i++){
   int v=32+i%300*192/300;
   a[i]=Ultra.rgb(v,v,v);
  }
  byte[] ramp=Regional.calibrated(a.clone(),100,85,false,false,false);
  assert Arrays.equals(ramp,Regional.calibrated(a.clone(),100,85,false,false,false));
  for(int i=0;i<a.length;i++)assert Vision.ink(ramp,i)<=1;
  for(int y:new int[]{96,128,160}){
   Arrays.fill(a,Ultra.rgb(y,y,y));
   byte[] raw=Regional.calibrated(a,100,85,false,false,false);
   int white=0,energy=0;
   for(int i=0;i<a.length;i++)white+=Vision.ink(raw,i);
   assert Math.abs(255f*white/a.length-y)<2;
   for(int x=0;x<299;x++)for(int row=0;row<384;row+=32){
    int drift=0;
    for(int j=0;j<32;j++){
     int i=(row+j)*300+x;
     drift+=Vision.ink(raw,i)-Vision.ink(raw,i+1);
    }
    energy+=drift*drift;
   }
   assert energy<36*299*12:"gray streaks "+y+" "+energy;
  }
  // Walk through the whole transition and check for abrupt coverage jumps.
  double last=-1;
  for(int span=6;span<=25;span++){
   Arrays.fill(a,Ultra.rgb(128,128,128+span));
   byte[] raw=Regional.calibrated(a,100,85,false,false,false);
   int colored=0;
   for(int i=0;i<a.length;i++)if(Vision.ink(raw,i)>1)colored++;
   double fraction=colored/(double)a.length;
   if(last>=0)assert Math.abs(fraction-last)<.12:"coverage jump "+span+" "+last+" "+fraction;
   last=fraction;
  }
  for(int tone:new int[]{2,4}){
   int previous=0;
   for(int spread=0;spread<=8;spread++){
    Arrays.fill(a,tone==2?Ultra.rgb(128,128,128-spread):Ultra.rgb(128,128,128+spread));
    byte[] raw=Regional.calibrated(a,100,85,false,false,false);
    int count=0;
    for(int i=0;i<a.length;i++){
     int ink=Vision.ink(raw,i);
     assert ink<=1||ink==tone;
     if(ink==tone)count++;
    }
    if(spread>0)assert count>previous&&count-previous<a.length/30;
    previous=count;
   }
  }
 }
 static void warmthChecks(){
  Panel plus=OpenInk.tables(null)[SpectraLooks.STANDARD_PLUS].brightness(-5);
  int beige=plus.mapped(0xffdbbe90);
  assert (beige&255)>130&&(beige&255)<=135;
  assert (beige>>>8)==0xffd1b0;
  int[] pixels=new int[120*160];
  Arrays.fill(pixels,beige);
  byte[] raw=Regional.calibrated(pixels,100,70,false,false,false,64,true);
  int yellow=0;
  for(int i=0;i<pixels.length;i++)if(Vision.ink(raw,i)==2)yellow++;
  assert yellow>pixels.length*.24&&yellow<pixels.length*.28;
  assert plus.mapped(0xfff8d940)==0xffecc936;
  assert plus.mapped(0xff808080)==0xff636363;
 }
 static void redChecks(){
  warmthChecks();
  Panel plus=OpenInk.tables(null)[SpectraLooks.STANDARD_PLUS].brightness(-5);
  for(int c:new int[]{0xffed2036,0xffd92440,0xffb42032,0xffff0000}){
   int r=c>>16&255,g=c>>8&255,b=c&255;
   assert Prism.violetWeight(r,g,b)==0;
   int target=plus.mapped(c);
   assert Prism.violetWeight(target>>16&255,target>>8&255,target&255)==0;
   int[] pixels=new int[120*160];
   Arrays.fill(pixels,target);
   byte[] raw=Regional.calibrated(pixels,100,70,false,false,false,64,true);
   int red=0,blue=0;
   for(int i=0;i<pixels.length;i++){
    int n=Vision.ink(raw,i);
    if(n==3)red++;
    if(n==4)blue++;
   }
   assert red>pixels.length/2&&blue*6<red:Integer.toHexString(c)+" red="+red+" blue="+blue;
  }
  double last=0;
  for(int b=30;b<=220;b++){
   double w=Prism.violetWeight(220,30,b);
   assert w>=last&&w-last<.03;
   last=w;
  }
  assert last==1;
 }
 static void violetChecks(){
  for(int c:new int[]{0xffed53d1,0xff7849d8,0xffe6c8dd,0xfff8dfef}){
   int r=c>>16&255,g=c>>8&255,b=c&255;
   int target=Prism.target(r,g,b,true);
   int dr=(target>>16&255)-(target>>8&255),db=(target&255)-(target>>8&255);
   assert dr>0&&db>0;
   assert Math.abs(dr*(b-g)-db*(r-g))<2*(r+b-2*g);
   int[] pixels=new int[120*160];
   Arrays.fill(pixels,target);
   byte[] raw=Regional.calibrated(pixels,100,70,false,false,false,64,true);
   int[] dots=new int[6];
   for(int i=0;i<pixels.length;i++){
    int n=Vision.ink(raw,i);
    dots[n]++;
    assert pixels[i]==Photo.palette[n];
   }
   assert dots[3]>0&&dots[4]>0&&dots[2]==0&&dots[5]==0:Arrays.toString(dots);
   if(g>190)assert dots[1]>dots[0]*4;
  }
  for(int c:new int[]{-1,0xff808080,0xff000000,0xff40bbfa,0xffffb290}){
   int[] pixels=new int[120*160];
   Arrays.fill(pixels,c);
   assert Arrays.equals(Regional.calibrated(pixels.clone(),100,70,false,false,false,64,false),
       Regional.calibrated(pixels,100,70,false,false,false,64,true));
  }
 }
 static void portraitChecks(){
  Panel plus=OpenInk.tables(null)[SpectraLooks.STANDARD_PLUS].brightness(-5);
  int skin=plus.mapped(0xffddb1b2),cool=plus.mapped(0xff475a6d);
  assert (skin>>16&255)>(skin>>8&255)+45;
  assert (cool&255)-(cool>>16&255)<34;
  int[] patch=new int[13*13];
  Arrays.fill(patch,skin);
  int y=Quality.luma(skin);
  assert Regional.portraitDetail(patch,13,6,6,y,3)==0;
  patch[84]=skin-0x0c0c0c;
  assert Regional.portraitDetail(patch,13,6,6,y-12,3)<-3;
  patch[84]=skin+0x080808;
  assert Regional.portraitDetail(patch,13,6,6,y+8,3)>2;
  Arrays.fill(patch,0xff202020);
  patch[84]=skin;
  assert Regional.portraitDetail(patch,13,6,6,y,3)==0;
 }
 public static void main(String[] args){
  portraitChecks();
  redChecks();
  violetChecks();
  shadowSwitch();
  shadowSharpening();
  grayRamps();
  assert Regional.DEFAULT_CUTOFF==64;
  gradients();
  skyStreaks();
  for(int c:new int[]{0xff9ac0d5,0xff989e98,0xffffdfcc,0xffdddddd})
   assert Regional.highlight(c)==c;
  int last=0;
  for(int l=210;l<=255;l++){
   int next=Quality.luma(Regional.highlight(Ultra.rgb(l,l,l)));
   assert next>=last;
   last=next;
  }
  for(int c:new int[]{0xfff6f4f0,0xfff5f4eb,0xfffff7ed}){
   int[] shine=new int[19200];
   Arrays.fill(shine,0xff989e98);
   for(int i=0;i<shine.length;i++)if(i%120>=30&&i%120<55)shine[i]=c;
   Look look=new Look();Look.frameDefault(look,true);look.auto=false;look.mode=Look.REGIONAL;
   byte[] wire=look.renderColor(shine,OpenInk.tables(null),Studio.PAPER);
   for(int i=0;i<shine.length;i++)if(i%120>=30&&i%120<55)
    assert shine[i]==-1&&Vision.ink(wire,i)==1;
  }
  int[] step=new int[19200];
  for(int i=0;i<step.length;i++)step[i]=i%120<60?0xff404040:0xffc0c0c0;
  int[] edge=step.clone();
  Silk.soften(edge,0);
  assert Arrays.equals(step,edge);
  Silk.soften(edge,35);
  int at=120*40+59;
  assert (edge[at]&255)>64&&(edge[at+1]&255)<192;
  assert edge[at-1]==step[at-1];
  step[at]=0xff303030;
  Silk.soften(step,35);
  assert (step[at]&255)>60;
  for(int n:new int[]{0,35,100}){
   Look v=new Look();v.auto=false;v.mode=Silk.MODE;v.softness=n;
   Look copy=new Look();Look.restore(copy,Look.encodeLook(v),OpenInk.tables(null));
   assert copy.softness==n&&copy.softEdges();
  }
  assert Silk.saturation(0xffff0022,150)<Silk.saturation(0xff9999aa,150);
  assert Silk.saturation(0xffcc9475,150)<140;
  assert Silk.detail(100)<50&&Silk.detail(10)==10;
  int[] silkSample=new int[19200];
  for(int i=0;i<silkSample.length;i++)silkSample[i]=i%120<60?0xff506070:0xffeecfa1;
  int[] clean=silkSample.clone();
  Silk.smooth(silkSample,120,0,0,120,160,true);
  assert Arrays.equals(silkSample,clean);
  silkSample[250]=0xff606060;
  Silk.smooth(silkSample,120,0,0,120,160,true);
  assert RegionalDetail.gap(silkSample[250],clean[250])<16;
  for(int[] modes:new int[][]{ExtraDither.colour,ExtraDither.mono})
   assert Serpentine.fromPicker(modes,modes.length+11)==Silk.MODE;
  int[] mix=new int[27];
  mix[0]=60;
  assert HueMixer.apply(0xffff0000,mix)==0xffffff00;
  assert HueMixer.apply(0xff777777,mix)==0xff777777;
  assert HueMixer.apply(0xff00ff00,mix)==0xff00ff00;
  assert HueMixer.band(0xff777777)==-1;
  assert HueMixer.band(0xffdb9872)==8;
  assert HueMixer.band(0xffff00bb)==7;
  mix[0]=0;mix[1]=-100;
  assert HueMixer.apply(0xffff0000,mix)==0xff808080;
  mix[1]=0;mix[2]=100;
  assert HueMixer.apply(0xffff0000,mix)==-1;
  Panel[] tables=OpenInk.tables(null);
  // Compare simulated paper channels, not the RGB preview swatches.
  for(int sample:new int[]{0xff41cfff,0xffb575b1,0xffecd16f,0xff5b6f84,0xffc696be,0xff508240}){
    int[] flat=new int[300*400];
    Arrays.fill(flat,sample);
    Look test=new Look();
    Look.frameDefault(test,true);
    byte[] reference=test.renderColor(flat.clone(),tables,Studio.PAPER);
    test.auto=false;test.mode=Look.REGIONAL;
    byte[] result=test.renderColor(flat,tables,Studio.PAPER);
    for(int shift=0;shift<=16;shift+=8){
      long delta=0;
      for(int i=0;i<flat.length;i++){
        int ink=Vision.ink(result,i);
        assert flat[i]==Photo.palette[ink];
        delta+=(Studio.PAPER[ink]>>shift&255)-(Studio.PAPER[Vision.ink(reference,i)]>>shift&255);
      }
      assert Math.abs(delta)<2L*flat.length:Integer.toHexString(sample)+" channel "+shift;
    }
  }
  Look v=new Look();v.auto=false;v.mode=Look.REGIONAL;v.strength=100;
  int[] pixels=new int[19200];
  Random ran=new Random(123);
  for(int i=0;i<pixels.length;i++)pixels[i]=ran.nextInt()|0xff000000;
  for(int slot=0;slot<tables.length;slot++){
    v.selectTable(slot);
    int[] src=pixels.clone();
    byte[] once=v.renderColor(src,tables,Studio.PAPER);
    int[] mapped=pixels.clone();
    Look.applyTable(mapped,tables[slot]);v.selectTable(-1);
    // Compare one explicit lookup with the same ink selector. Switching
    // calibration off would also turn off Standard+ pastel coverage.
    byte[] expected=slot==SpectraLooks.STANDARD_PLUS
        ?Regional.calibrated(mapped,v.strength,v.edges(),false,false,false,v.shadowCutoff,true)
        :v.renderColor(mapped,tables,Studio.PAPER);
    assert Arrays.equals(once,expected):"double mapping in slot "+slot;
  }
  v.profile=Profile.MANGA;
  for(byte q:v.renderColor(pixels,tables,Studio.PAPER))assert (q&0xee)==0;
  int[] page=new int[1920000];
  for(int i=0;i<page.length;i++){
   int x=i%1200;
   page[i]=x<600?0xff000000|((x*255/599)*0x010101):ran.nextInt()|0xff000000;
   if(x==300)page[i]=0xff000000;
  }
  byte[] packed=Regional.raster(page,100,85,false);
  for(int i=0;i<page.length;i++){
   int code=(packed[i/2]>>((i&1)==0?4:0))&15;
   assert code<=6&&code!=4;
   if(i%1200<600)assert code<=1;
   if(i%1200==300)assert code==0;
   assert page[i]==Photo.palette[code==6?5:code==5?4:code];
  }
  System.out.println("HSL, skin selection, adaptive routing, neutral ramp, monochrome, contour and full wire raster passed");
 }
}
