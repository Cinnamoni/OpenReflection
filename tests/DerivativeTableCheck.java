// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;

/** Synthetic LUTs only: do not include vendor assets or depend on an installed app. */
final class DerivativeTableCheck {
 static final int[] DERIVATIVES={1,2,3,4,5,6,7,8,9,10,11,12,13,14};
 static int[] camera(){
  int[] p=Studio.PAPER.clone();
  p[2]-=0x001400;p[3]-=0x160000;p[4]+=0x001200;p[5]-=0x000011;
  return p;
 }
 static int span(int c){return Cartoon.spread(c>>16&255,c>>8&255,c&255);}
 static int y(int c){return Quality.luma(c);}
 static void verify(DerivedTableBank bank,Panel parent){
  assert bank.base==parent;
  PanelBank initial=bank.bank(0,false);
  assert initial.panels[1]==null&&initial.panels[6]==null&&initial.panels[7]==null;
  for(int id:new int[]{13,1,7,2,3,4,5,6,8,9,10,11,12,14}){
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
  for(int id:new int[]{1,16,32,33,34,36,37,38})assert all[SpectraLooks.slot(id)]==Skipper.table();
  for(int slot:new int[]{15,16,17,18,20,21,22})assert all[slot]==null;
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
  DerivedTableBank standard=new DerivedTableBank(null,null);
  DerivedTableBank measured=new DerivedTableBank(camera(),null);
  DerivedTableBank unavailable=new DerivedTableBank(new int[6],null);
  assert unavailable.base==Skipper.table();
  assert standard.baseName.equals("Skipper");
  assert measured.baseName.equals("My Frame");
  assert measured.base==measured.bank(SpectraLooks.slot(39),false).panels[SpectraLooks.slot(39)];
  verify(standard,Skipper.table());verify(measured,measured.base);
  for(int id:DERIVATIVES){
   Panel a=standard.bank(id,false).panels[id],b=measured.bank(id,false).panels[id];
   int ab=0;
   for(int rgb=0;rgb<0xffffff;rgb+=7919){
    if(a.mapped(rgb)!=b.mapped(rgb))ab++;
   }
   assert ab>0:"each derivative must respond to base changes "+id;
  }
  Map<String,Integer> key=Map.of("Color",18);
  RasterMemo memo=new RasterMemo(8);
  PanelBank a=standard.bank(1,false),b=measured.bank(1,false);
  assert memo.find(key,a.generation)==null;
  memo.save(key,new byte[]{1});
  assert memo.find(key,standard.bank(2,false).generation)!=null;
  assert memo.find(key,b.generation)==null;
  memo.save(key,new byte[]{2});
  // Auto and explicit Official dither must keep Adaptive's inherited selector
  // and not apply a second LUT after the local-detail blend.
  Panel[] slots=measured.bank(6,false).panels;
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
  System.out.println("14 derivative intentions, two parent sources, lazy bank, cache and inherited selectors passed");
 }
}
