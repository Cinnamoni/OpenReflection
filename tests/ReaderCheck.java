package org.openreflection.handoff;
import java.io.*;
import java.util.*;
import java.util.zip.*;
class ReaderCheck {
 static void entry(ZipOutputStream out,String name,String value)throws Exception{
  out.putNextEntry(new ZipEntry(name));out.write(value.getBytes("UTF-8"));out.closeEntry();
 }
 static void archive(boolean epub)throws Exception{
  File f=File.createTempFile("reader",epub?".epub":".cbz");
  try{
   try(ZipOutputStream out=new ZipOutputStream(new FileOutputStream(f))){
    if(epub){
     entry(out,"META-INF/container.xml","<container xmlns='urn:container'><rootfiles><rootfile full-path='OPS/content.opf'/></rootfiles></container>");
     entry(out,"OPS/content.opf","<package xmlns='urn:pkg'><manifest><item href='ch/a.xhtml' id='a'/><item href='ch/b.xhtml' id='b'/></manifest><spine><itemref idref='b'/><itemref idref='a'/></spine></package>");
     entry(out,"OPS/ch/a.xhtml","<html><body><p>Å æ ø こんにちは</p></body></html>");
     entry(out,"OPS/ch/b.xhtml","<!DOCTYPE html><html xmlns='http://www.w3.org/1999/xhtml'><head><title>Title</title></head><body><p>First &amp; second</p><img src='../images/p%201.png'/><p>Next</p></body></html>");
     entry(out,"OPS/images/p 1.png","fixture");
    }else{
     for(String s:new String[]{"10.jpg","2.jpg","1.jpg","note.txt","__MACOSX/7.jpg"})entry(out,s,"fixture");
    }
   }
   try(ZipFile z=new ZipFile(f)){
    List<Publication.Part> p=Publication.read(z);
    if(epub){
     assert p.size()==4;assert p.get(0).content.equals("First & second");
     assert p.get(1).image&&p.get(1).content.equals("OPS/images/p 1.png");
     assert p.get(2).content.equals("Next");assert p.get(3).content.equals("Å æ ø こんにちは");
    }else{assert p.size()==3;assert p.get(1).content.equals("2.jpg");assert p.get(2).content.equals("10.jpg");}
   }
  }finally{f.delete();}
 }
 public static void main(String[] args)throws Exception{
  archive(false);archive(true);
  int[] px=new int[19200];
  for(int x=80;x<118;x++)for(int y=0;y<160;y++)px[y*120+x]=((x+y)%2==0)?-1:0xff000000;
  assert FrameTools.focus(px,120,160,.45f,true)>.7;
  assert FrameTools.focus(px,120,160,1,false)==.5f;
  assert FrameTools.snap(608,1600,1200,60)==600;
  assert FrameTools.snap(-200,1600,1200,60)==340;
  assert FrameTools.snap(1600,1600,1200,60)==860;
  int[] page=new int[1920000];Arrays.fill(page,-1);page[0]=0xff000000;
  byte[] raw=FrameTools.mono(page);assert raw.length==960000&&raw[0]==1&&raw[40]==17;
  int[] swatch=new int[4800];Arrays.fill(swatch,0xff234567);
  FrameTools.blur(swatch,60,80);assert FrameTools.mean(swatch)==0xff234567;
  Random rng=new Random(11);
  for(int i=0;i<px.length;i++)px[i]=rng.nextInt()|0xff000000;
  for(Profile pr:Profile.values()){
   int[] prepared=px.clone();pr.prepare(prepared,0,0,120,160,65,20);
   for(int mode=-1;mode<6;mode++){
    int[] p=prepared.clone();byte[] bits=pr.raster(p,new Panel[3],Math.max(mode,0),mode<0,100,pr.edges);
    assert bits.length==9600;
    for(int i=0;i<p.length;i++){
     int index=0;while(Photo.palette[index]!=p[i])index++;
     assert ((bits[i/2]>>((i%2==0)?4:0))&15)==Photo.codes[index];
    }
   }
  }
  for(int n:new int[]{2,4,5,8})Pixel.pc(px.clone(),n,100);
  {
   Panel panel=OpenInk.tables(null)[0];assert panel.raster(px.clone(),100,70).length==9600;
   assert Cartoon.raster(px.clone(),panel,100,90).length==9600;
  }
  System.out.println("EPUB, CBZ, framing, monochrome and thumbnail render checks passed");
 }
}
