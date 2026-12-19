package org.openreflection.handoff;
import java.util.*;
class PrintCheck {
 static void celShade(Panel[] tables){
  assert Profile.ANIME.ordinal()==2&&Profile.KUWAHARA.ordinal()==21;
  int[] p=new int[120*160];
  for(int i=0;i<p.length;i++){
   int x=i%120,y=i/120;
   p[i]=x==60?0xff393039:x>60?0xff8d528f:0xffefb698+(((x+y)&1)*6-3)*65793;
  }
  int glint=80*120+90;
  p[glint]=0xffeeeeee;
  Profile.CEL_SHADE.prepare(p,0,0,120,160,0,0);
  assert p[glint]==-1;
  assert Cartoon.distance(p[1210],p[1211])<4;
  for(int y=1;y<159;y++){
   assert p[y*120+60]==0xff000000;
   assert Cartoon.distance(p[y*120+59],0xffefb698)<=3;
   assert p[y*120+61]==p[y*120+70];
  }
  int[] weights=new int[6];
  for(int c:new int[]{0xffefb698,0xffad6add,0xffed90ad,0xfff6f6f6}){
   CelShade.separate(SpectraRange.map(c),weights);
   assert Arrays.stream(weights).sum()==255&&Arrays.stream(weights).min().getAsInt()>=0;
   assert weights[5]==0;
   if((c&255)>(c>>8&255))assert weights[2]==0;
  }
  Look v=new Look();Look.frameDefault(v,false);v.profile=Profile.CEL_SHADE;v.selectTable(-1);
  Look saved=new Look();Look.restore(saved,Look.encodeLook(v),tables);
  assert saved.profile==Profile.CEL_SHADE;
  byte[] wire=v.renderColor(p,tables,Studio.PAPER);
  assert Arrays.equals(p,Studio.unpack(wire,Photo.palette));
  assert p[glint]==Photo.palette[1]&&p[glint-30]==Photo.palette[0];
  int[] full=new int[1200*1600];
  Arrays.fill(full,0xffefb698);
  Profile.CEL_SHADE.prepare(full,0,0,1200,1600,0,0);
  assert v.renderColor(full,tables,Studio.PAPER).length==960000;
  for(int c:full)assert c!=Photo.palette[5]&&c!=Photo.palette[4];
  System.out.println("Cel Shade fill smoothing, line and glint protection, mixtures, preset and wire passed");
 }
 public static void main(String[] args)throws Exception{
  Set<Integer> profiles=new HashSet<>(),patterns=new HashSet<>();
  Panel[] tables={OnceCheck.sentinel(),null,null,null,null,null};
  celShade(tables);
  int[] patch=new int[19200];
  for(int i=0;i<patch.length;i++)patch[i]=Ultra.rgb(i%120*2,i/160*2,i%256);
  for(Profile style:Profile.values())if(!style.full()&&style.ordinal()>=Profile.CITY.ordinal()){
   int[] p=patch.clone();style.prepare(p,0,0,120,160,0,0);
   assert profiles.add(Arrays.hashCode(p)):style.title;
  }
  assert profiles.size()==13;
  assert Profile.NIGHT.ordinal()==6;
  for(int n=25;n<=34;n++){
   Look look=new Look();look.auto=false;look.mode=n;
   assert !OptionGuide.description(4,PrintDither.names[n-25]).isEmpty();
   Look t=new Look();Look.restore(t,Look.encodeLook(look),tables);
   assert !t.auto&&t.mode==n;
   int[] p=new int[1920000];
   for(int i=0;i<p.length;i++)p[i]=Ultra.rgb(i%1200*255/1199,i/1200*255/1599,(i/1200+i%1200)%256);
   byte[] raw=t.renderColor(p,tables,Studio.PAPER);
   assert Arrays.equals(p,Studio.preview(raw,Photo.palette));
   assert patterns.add(Arrays.hashCode(raw)):n;
   int[] flat=new int[19200];Arrays.fill(flat,0xff9c635a);
   t.renderColor(flat,tables,Studio.PAPER);
   int[] counts=new int[6];for(int c:flat)for(int k=0;k<6;k++)if(c==Photo.palette[k])counts[k]++;
   if(n==27){assert flat[0]!=flat[1]&&flat[0]==flat[121];Arrays.sort(counts);assert counts[4]==9600&&counts[5]==9600;}
   if(n==28||n==29){
    assert counts[n==28?1:0]==1920;
    Arrays.sort(counts);assert counts[4]==3840&&counts[5]==13440;
   }
   Arrays.fill(flat,0xffaaaaaa);t.selectTable(0);
   for(byte b:t.renderColor(flat,tables,Studio.PAPER))assert b==0:n;
   t.profile=Profile.MANGA;
   for(byte b:t.renderColor(patch.clone(),tables,Studio.PAPER))assert (b&0xee)==0;
  }
  boolean[] rank=new boolean[16];
  for(int i=0;i<16;i++){
   int k=PrintDither.threshold(30,i%4,i/4)/16;
   assert !rank[k];rank[k]=true;
  }
  System.out.println("10 new profiles and 10 print patterns, exact ratios, full output, presets and single pass passed");
 }
}
