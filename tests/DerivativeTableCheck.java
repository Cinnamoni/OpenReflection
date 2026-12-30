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
 static void selectedBases(){
  Panel imported=Skipper.refined();
  int[] samples=camera();
  for(String choice:DerivedTableBank.choices(true,true)){
   DerivedTableBank bank=new DerivedTableBank(samples,imported,choice);
   String resolved=DerivedTableBank.resolved(choice,true,true);
   assert bank.baseName.equals(resolved);
   PanelBank before=bank.bank(0,false);
   assert before.derivativeBase.equals(resolved)&&before.derivativeParent==bank.base;
   assert bank.matches(samples,imported,choice);
   assert !bank.matches(samples,imported,choice.equals("Ideal")?"Skipper":"Ideal");
   if(!bank.base.spectraCoordinates())verify(bank,bank.base);
   else{
    if(resolved.equals("Ideal"))assert bank.base==Skipper.ideal();
    if(resolved.equals("Skipper Refined"))assert bank.base==Skipper.refined();
    if(resolved.equals("Imported"))assert bank.base==imported;
    for(int id:DERIVATIVES){
     PanelBank snapshot=bank.bank(id,false);
     Panel derivative=snapshot.panels[id];
     assert derivative.spectraCoordinates():"lost spectral basis "+id;
     assert !derivative.hasCameraInkCoordinates();
     try{derivative.exportCameraLut();throw new AssertionError("style is not an exportable base");}
     catch(IllegalStateException expected){}
     assert snapshot.generation==before.generation;
     assert snapshot.derivativeIdentity().equals(before.derivativeIdentity());
     for(int k=0;k<3;k++)for(int ink=0;ink<6;ink++)
      assert derivative.component(ink,k)==bank.base.component(ink,k);
     for(int i=0;i<262144;i+=129){
      assert derivative.choose(i)==bank.base.choose(i);
      if(id==6)continue;
      int rgb=Ultra.rgb((i>>12)*255/63,(i>>6&63)*255/63,(i&63)*255/63);
      int patched=style(id,rgb);
      if(id==7)patched=Balanced.map(patched);
      assert derivative.node(i)==bank.base.mapped(patched):"RGB input patch "+id+" "+i;
     }
     for(int endpoint:new int[]{0,1}){
      int[] pixels=new int[19200];Arrays.fill(pixels,Photo.palette[endpoint]);
      for(byte packed:derivative.raster(pixels,100,0))assert packed==17*endpoint:"spectral endpoint "+id;
     }
     int[] sampleImage=new int[19200];
     for(int i=0;i<sampleImage.length;i++)sampleImage[i]=0xff000000|(i*56231&0xffffff);
     Look preview=new Look();preview.selectTable(id);preview.profile=Profile.ANIME;
     preview.auto=false;preview.mode=Look.OFFICIAL;preview.finishControls(0,false);
     assert Arrays.equals(preview.renderColor(sampleImage.clone(),snapshot.panels,Studio.PAPER),
       derivative.raster(sampleImage.clone(),100,0));
     Panel bright=derivative.brightness(12);
     int c=0xff4488ee;
     assert bright.mapped(c)==derivative.mapped(bright.compensate(c));
     if(id==6)assert derivative.styles[0]==bank.base;
     if(id==1||id==6){
      Panel dense=derivative.prepareForRaster(1920000);
      assert dense.spectraCoordinates();
      for(int color=0;color<0xffffff;color+=7919)assert dense.mapped(color)==derivative.mapped(color);
      assert Arrays.equals(dense.raster(sampleImage.clone(),100,0),derivative.raster(sampleImage.clone(),100,0));
     }
    }
   }
   Panel[] all=bank.bank(0,true).panels;
   assert all[SpectraLooks.slot(40)]==Skipper.table();
   assert all[SpectraLooks.slot(41)]==Skipper.ideal();
   assert all[SpectraLooks.slot(42)]==Skipper.refined();
   assert all[SpectraLooks.slot(35)]==imported;
  }
  assert new DerivedTableBank(null,null,"My Frame").base==Skipper.table();
  assert new DerivedTableBank(samples,null,"Imported").baseName.equals("My Frame");
  assert !DerivedTableBank.choices(false,false).contains("My Frame");
  assert !DerivedTableBank.choices(false,false).contains("Imported");
  assert DerivedTableBank.resolved("retired",false,false).equals("Skipper");
  // Catalogue proof identity follows only effective parent inputs, including
  // same-name replacements, without allocating a derived or camera grid.
  int[] nextSamples=samples.clone();nextSamples[2]^=0x000100;
  assert DerivedTableBank.previewIdentity("Automatic",samples,imported)
    .equals(DerivedTableBank.previewIdentity("My Frame",samples.clone(),null));
  assert !DerivedTableBank.previewIdentity("My Frame",samples,imported)
    .equals(DerivedTableBank.previewIdentity("My Frame",nextSamples,imported));
  assert DerivedTableBank.previewIdentity("Skipper",samples,imported)
    .equals(DerivedTableBank.previewIdentity("Skipper",nextSamples,Skipper.table()));
  assert DerivedTableBank.previewIdentity("Imported",samples,Skipper.table())
    .equals(DerivedTableBank.previewIdentity("Imported",nextSamples,Skipper.table()));
  assert !DerivedTableBank.previewIdentity("Imported",samples,imported)
    .equals(DerivedTableBank.previewIdentity("Imported",samples,Skipper.table()));
  assert DerivedTableBank.previewIdentity("Imported",samples,null)
    .equals(DerivedTableBank.previewIdentity("Automatic",samples,null));
  // A same-labelled replacement must change patch output and both in-memory
  // and persistent cache identities without materializing any sibling grids.
  DerivedTableBank old=new DerivedTableBank(null,Skipper.table(),"Imported");
  DerivedTableBank replacement=new DerivedTableBank(null,imported,"Imported");
  PanelBank first=old.bank(6,false),second=replacement.bank(6,false);
  assert first.derivativeBase.equals(second.derivativeBase);
  assert !first.derivativeIdentity().equals(second.derivativeIdentity());
  assert first.generation!=second.generation;
  java.io.File temp=null;
  try{
   temp=java.nio.file.Files.createTempDirectory("derivative-memo").toFile();
   String project="123456789012";
   FileMemo original=new FileMemo(temp,project,Map.of("derivativeLutIdentity",first.derivativeIdentity()),Studio.PAPER);
   FileMemo updated=new FileMemo(temp,project,Map.of("derivativeLutIdentity",second.derivativeIdentity()),Studio.PAPER);
   original.write(new byte[9600]);
   assert original.load()!=null&&updated.load()==null:"same-name replacement cannot reuse disk raster";
   FileMemo.remove(temp,project);
  }catch(java.io.IOException error){throw new AssertionError(error);}
  finally{if(temp!=null){new java.io.File(temp,"tiles").delete();temp.delete();}}
  for(int id:DERIVATIVES){
   Panel a=old.bank(id,false).panels[id],b=replacement.bank(id,false).panels[id];
   boolean different=false;
   for(int c=0;c<0xffffff;c+=7919)if(a.mapped(c)!=b.mapped(c)){different=true;break;}
   assert different:"rebase must change derivative "+id;
  }
  Panel[] classic=OpenInk.tables(samples,"Ideal",null);
  assert classic[1].spectraCoordinates();
  assert OpenInk.tables(samples,"Skipper",null)[1].spectraCoordinates()==false;
  assert OpenInk.tables(samples,"Ideal",null)[1].mapped(0xff4488ee)==classic[1].mapped(0xff4488ee);
 }
 public static void main(String[] args){
  intent();
  selectedBases();
  assert DerivedTableBank.DEFAULT_PREFERENCE.equals("Skipper Refined");
  for(int[] samples:new int[][]{null,camera()}){
   DerivedTableBank defaults=new DerivedTableBank(samples,null,DerivedTableBank.DEFAULT_PREFERENCE);
   assert defaults.base==Skipper.refined();
   assert defaults.bank(SpectraLooks.slot(42),false).panels[SpectraLooks.slot(42)]==Skipper.refined();
   assert defaults.bank(SpectraLooks.slot(40),false).panels[SpectraLooks.slot(40)]==Skipper.table();
  }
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
  System.out.println("14 derivative intentions, selectable parent LUTs, spectral RGB-input patches, lazy bank and cache identity passed");
 }
}
