package org.openreflection.handoff;
import java.util.*;
import java.time.YearMonth;
import java.io.*;
import java.nio.file.Files;
public class AdvancedCheck {
 public static void main(String[] args)throws Exception{
  for(int n=2;n<=12;n++)for(int mode=0;mode<3;mode++)for(int m:new int[]{0,36,110})for(int gap:new int[]{0,16,60}){
   int[][] a=PlanGrid.tiles(n,mode,m,gap);
   assert a.length==n;
   for(int i=0;i<n;i++){
    int[] b=a[i];assert b[0]>=m&&b[1]>=m&&b[2]<=1200-m&&b[3]<=1600-m;
    assert b[0]<b[2]&&b[1]<b[3];
    for(int j=0;j<i;j++){
     int[] q=a[j];assert b[2]+gap<=q[0]||q[2]+gap<=b[0]||b[3]+gap<=q[1]||q[3]+gap<=b[1];
    }
   }
  }
  for(int y=2000;y<2400;y++)for(int m=1;m<=12;m++){
   YearMonth month=YearMonth.of(y,m);
   assert PlanGrid.offset(month)>=0&&PlanGrid.offset(month)+month.lengthOfMonth()<=42;
  }
  assert PlanGrid.offset(YearMonth.of(2024,1))==0;
  System.out.println("297 collage layouts and 4800 calendar months passed");
  boolean[] used=new boolean[4096];
  for(int rank:Noise.TILE){assert !used[rank];used[rank]=true;}
  double[] r=Colour.lab(0xffff0000);
  assert Math.abs(r[0]-.627955)<.00001&&Math.abs(r[1]-.224863)<.00001&&Math.abs(r[2]-.125846)<.00001;
  int[] bands=new int[8];
  for(int x=0;x<0x1000000;x+=123)assert Colour.tune(0xff000000|x,bands)==(0xff000000|x);
  bands[0]=-100;int gray=Colour.tune(0xffcc2222,bands);
  assert Cartoon.spread(gray>>16&255,gray>>8&255,gray&255)==0;
  assert Colour.tune(0xff33cc33,bands)==0xff33cc33;
  bands[6]=bands[7]=100;assert Quality.luma(Colour.tune(0xff333333,bands))>51;
  assert Quality.luma(Colour.tune(0xffcccccc,bands))<204;
  int[] p=new int[1920000];
  for(int mode:new int[]{9}){
   for(int i=0;i<p.length;i++)p[i]=i<12000?Photo.palette[i%6]:0xff000000|((i*89927)&0xffffff);
   byte[] codes=Colour.raster(p,mode,100,70,false);
   for(int i=0;i<12000;i++)assert p[i]==Photo.palette[i%6];
   assert Arrays.equals(p,Studio.preview(codes,Photo.palette));
   Look settings=new Look();settings.mode=mode;settings.auto=false;settings.bands=bands.clone();
   Look restored=new Look();Look.restore(restored,Look.encodeLook(settings),new Panel[3]);
   assert restored.mode==mode&&Arrays.equals(restored.bands,bands);
  }
  Look old=new Look();
  Look.restore(old,"2,0,4,0,1,103,4,106,76,4,99,4,1,5,42,72,90,0,0,0,0,",new Panel[3]);
  assert old.profile==Profile.ANIME&&old.mode==4&&old.sat==103&&old.bands[0]==0;
  System.out.println("OKLab, noise ranks, six inks, selective colour, tone and preset migration passed");
  byte[] source=new byte[Studio.SIZE];
  for(int i=0;i<source.length;i++)source[i]=(byte)(Photo.codes[i%6]<<4|Photo.codes[(i/6)%6]);
  ByteArrayOutputStream encoded=new ByteArrayOutputStream();InkPng.write(encoded,source);
  if(args.length>0)Files.write(new File(args[0]).toPath(),encoded.toByteArray());
  DataInputStream png=new DataInputStream(new ByteArrayInputStream(encoded.toByteArray()));
  assert png.readLong()==0x89504e470d0a1a0aL;
  for(String expected:new String[]{"IHDR","PLTE","IDAT","IEND"}){
   int len=png.readInt();byte[] type=new byte[4],data=new byte[len];png.readFully(type);png.readFully(data);
   assert new String(type,"US-ASCII").equals(expected);
   java.util.zip.CRC32 check=new java.util.zip.CRC32();check.update(type);check.update(data);
   assert png.readInt()==(int)check.getValue();
   if(expected.equals("IDAT"))try(java.util.zip.InflaterInputStream in=new java.util.zip.InflaterInputStream(new ByteArrayInputStream(data))){
    for(int i=0;i<source.length;i++){if(i%600==0)assert in.read()==0;assert in.read()==(i%6)*16+i/6%6;}
    assert in.read()==-1;
   }
  }
  System.out.println("Indexed PNG checksums and every pixel passed");
  File dir=Files.createTempDirectory("fav").toFile();
  try{
   byte[] chart=Studio.chart();Studio.pin(dir,chart);Studio.pin(dir,chart);
   assert Studio.list(dir).length==1;assert Arrays.equals(Studio.read(Studio.list(dir)[0]),chart);
  }finally{for(File f:dir.listFiles())f.delete();dir.delete();}
  System.out.println("Favourite deduplication and round-trip passed");
 }
}
