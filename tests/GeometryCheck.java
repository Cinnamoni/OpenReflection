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
 public static void main(String[] args)throws Exception{
  detailCheck();ridges();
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
