// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;

/** Synthetic LUTs only: do not include vendor assets or depend on an installed app. */
final class DerivativeTableCheck {
 static final int[] DERIVATIVES={1,2,3,4,5,6,7,8,9,10,11,12,13};
 static int[] camera(){
  int[] p=Studio.PAPER.clone();
  p[2]-=0x001400;p[3]-=0x160000;p[4]+=0x001200;p[5]-=0x000011;
  return p;
 }
 static Panel officialFixture(){
  int n=1<<18;
  byte[] bytes=new byte[50+4*n];
  // Independent calibrated targets and selectors, using a different ink model.
  int[] palette={0x080406,0xfbf8f4,0xf7d832,0xe02024,0x38a046,0x285ed4};
  for(int j=0;j<6;j++)for(int k=0;k<3;k++)bytes[32+j*3+k]=(byte)(palette[j]>>(16-8*k));
  for(int i=0;i<n;i++){
   int r=(i>>12)*255/63,g=(i>>6&63)*255/63,b=(i&63)*255/63;
   int c=Ultra.rgb((int)Math.round(.86*r+.12*g),(int)Math.round(.93*g+.05*b),
       (int)Math.round(.90*b+.08*r));
   for(int k=0;k<3;k++)bytes[50+i*3+k]=(byte)(c>>(16-k*8));
   bytes[50+3*n+i]=(byte)((i*7+i/64)%6);
  }
  return Panel.fromEI41(bytes);
 }
 static int span(int c){return Cartoon.spread(c>>16&255,c>>8&255,c&255);}
 static int y(int c){return Quality.luma(c);}
 static void verify(DerivedTableBank bank,Panel parent){
  assert bank.base==parent;
  PanelBank initial=bank.bank(0,false);
  assert initial.panels[1]==null&&initial.panels[6]==null&&initial.panels[7]==null;
  for(int id:new int[]{13,1,7,2,3,4,5,6,8,9,10,11,12}){
   PanelBank next=bank.bank(id,false);
   Panel table=next.panels[id];
   assert table!=null&&next.generation==initial.generation;
   assert bank.bank(id,false)==next;
   // Parent selectors and anchor values unchanged, including adaptive.
   for(int n=0;n<6;n++)for(int k=0;k<3;k++)assert parent.component(n,k)==table.component(n,k);
   for(int i=0;i<262144;i+=129){
    assert parent.choose(i)==table.choose(i);
    if(id==6)continue;
    int b=parent.node(i),expected=SpectraLooks.style(id,b>>16&255,b>>8&255,b&255);
    if(id==7)expected=Balanced.map(expected);
    assert table.node(i)==expected:"base-relative mapping "+id+" "+i;
   }
   if(id==6)assert table.styles[0]==parent;
  }
  assert initial.panels[1]==null:"previous snapshots must stay immutable";
  Panel[] all=bank.bank(0,true).panels;
  assert all[SpectraLooks.slot(34)]==Dke133.TABLE;
  assert all[SpectraLooks.slot(37)]==CommunityPalettes.painter();
  assert all[SpectraLooks.slot(38)]==CommunityPalettes.esp32();
  assert initial.generation==bank.bank(0,true).generation;
 }
 static int style(int id,int rgb){return SpectraLooks.style(id,rgb>>16&255,rgb>>8&255,rgb&255);}
 static void intent(){
  int skin=0xffc69378,sky=0xff538ac9,leaf=0xff4d8a42,pink=0xffcb71c6;
  int shadow=0xff2e3644,amber=0xffcf963f,neon=0xffce4999;
  assert y(style(1,skin))>y(skin)&&span(style(1,skin))<span(skin);
  assert span(style(2,sky))>span(sky);
  assert span(style(3,pink))>span(pink);
  assert y(style(4,pink))>y(pink)&&span(style(4,pink))<span(pink);
  assert y(style(5,shadow))>y(shadow);
  assert span(style(8,amber))>span(amber);
  assert span(style(9,leaf))>span(leaf);
  assert y(style(10,pink))>y(pink)&&span(style(10,pink))>span(pink);
  assert y(style(11,shadow))>y(style(5,shadow));
  assert span(style(12,neon))>span(neon)&&y(style(12,shadow))<y(shadow);
  assert y(style(13,0xff555555))<85&&y(style(13,0xffaaaaaa))>170;
  for(int id:DERIVATIVES)if(id!=6){
   int last=-1;
   for(int x=0;x<256;x++){
    int c=style(id,Ultra.rgb(x,x,x)),l=y(c);
    assert c==Ultra.rgb(l,l,l):"neutral cast "+id;
    assert l>=last:"grey reversal "+id+" "+x;last=l;
    if(x==0||x==255)assert l==x;
   }
  }
 }
 public static void main(String[] args){
  intent();
  Panel installed=officialFixture();
  DerivedTableBank standard=new DerivedTableBank(null,null,null);
  DerivedTableBank measured=new DerivedTableBank(camera(),null,null);
  DerivedTableBank official=new DerivedTableBank(camera(),installed,null);
  DerivedTableBank unavailable=new DerivedTableBank(new int[6],null,null);
  assert unavailable.base==Prism.base();
  assert standard.baseName.equals("Standard");
  assert measured.baseName.equals("My Frame");
  assert official.baseName.equals("Official");
  assert measured.base==measured.bank(SpectraLooks.slot(39),false).panels[SpectraLooks.slot(39)];
  verify(standard,Prism.base());verify(measured,measured.base);verify(official,installed);
  // Every derivative of My Frame, including Adaptive's component grids,
  // uses the exact calibrated interpolation path. Legacy corrected looks
  // also interpolate, while plain Standard retains its existing indexing.
  for(int id:DERIVATIVES){
   Panel m=measured.bank(id,false).panels[id];
   for(int c=0;c<0xffffff;c+=7919){
    assert m.mapped(c)==CameraLutCheck.reference(m,c):"Camera derivative "+id;
    assert Prism.base().mapped(c)==Prism.base().node(Panel.index(c));
    if(id==6)for(Panel style:m.styles)
     assert style.mapped(c)==CameraLutCheck.reference(style,c):"Adaptive camera component";
   }
  }
  for(int id:new int[]{14,SpectraLooks.STANDARD_PLUS}){
   Panel m=measured.bank(id,false).panels[id];
   for(int c=0;c<0xffffff;c+=7919)
    assert m.mapped(c)==CameraLutCheck.reference(m,c):"Legacy camera look "+id;
  }
  for(int id:DERIVATIVES){
   Panel a=standard.bank(id,false).panels[id],b=measured.bank(id,false).panels[id],c=official.bank(id,false).panels[id];
   int ab=0,bc=0;
   for(int rgb=0;rgb<0xffffff;rgb+=7919){
    if(a.mapped(rgb)!=b.mapped(rgb))ab++;
    if(b.mapped(rgb)!=c.mapped(rgb))bc++;
   }
   assert ab>0&&bc>0:"each derivative must respond to base changes "+id;
  }
  Map<String,Integer> key=Map.of("Color",18);
  RasterMemo memo=new RasterMemo(8);
  PanelBank a=standard.bank(1,false),b=measured.bank(1,false),c=official.bank(1,false);
  assert memo.find(key,a.generation)==null;
  memo.save(key,new byte[]{1});
  assert memo.find(key,standard.bank(2,false).generation)!=null;
  assert memo.find(key,b.generation)==null;
  memo.save(key,new byte[]{2});
  assert memo.find(key,c.generation)==null;
  // Auto and explicit Official dither must keep Adaptive's inherited selector
  // and not apply a second LUT after the local-detail blend.
  Panel[] slots=official.bank(6,false).panels;
  int[] input=new int[19200];
  for(int i=0;i<input.length;i++)input[i]=0xff000000|(i*56231&0xffffff);
  for(int amount:new int[]{-5,0,5}){
   Panel map=slots[6].brightness(amount);
   int[] pre=input.clone();Look.applyTable(pre,map);
   Look v=new Look();Look.frameDefault(v,true);v.selectTable(6);v.tableBrightness=amount;
   v.auto=false;v.mode=Look.OFFICIAL;v.finishControls(-1,true);
   byte[] expect=map.forMappedTargets().raster(pre.clone(),100,0);
   assert Arrays.equals(expect,v.renderColor(input.clone(),slots,Studio.PAPER));
  }
  System.out.println("13 derivative intentions, three parent sources, lazy bank, cache and inherited selectors passed");
 }
}
