package org.openreflection.handoff;
import java.io.*;
import java.nio.file.Files;
import java.util.*;
public class StudioCheck {
 public static void main(String[] args)throws Exception{
  byte[] a=Studio.chart(),orig=a.clone();
  int[] exact=Studio.preview(a,Photo.palette),paper=Studio.preview(a,Studio.PAPER);
  for(int i=0;i<6;i++){
   int j=((i/2)*533+260)*1200+i%2*600+300;
   assert exact[j]==Photo.palette[i]&&paper[j]==Studio.PAPER[i];
  }
  assert Arrays.equals(a,orig);
  int[] sample=new int[180*240];Random rnd=new Random(86);
  for(int i=0;i<sample.length;i++)sample[i]=0xff915843+rnd.nextInt(24)*65793;
  assert Studio.analyse(sample,180,240).profile==Profile.PEOPLE;
  for(int i=0;i<sample.length;i++)sample[i]=0xff305e25+rnd.nextInt(53)*65793;
  assert Studio.analyse(sample,180,240).profile==Profile.NATURE;
  for(int i=0;i<sample.length;i++)sample[i]=(i%180/22+i/180/32)%2==0?0xff83b6dd:0xffefcc98;
  assert Studio.analyse(sample,180,240).profile==Profile.ANIME;
  Arrays.fill(sample,0xff474f56);Studio.Plan plan=Studio.analyse(sample,180,240);
  assert plan.light>0&&plan.red>0&&plan.blue<0;
  Arrays.fill(sample,0xffeeeeee);assert Studio.analyse(sample,180,240).light<0;
  assert Studio.correct(-1,3,6,5,true)==-1;
  assert Studio.correct(0xff000000,3,6,5,true)==0xff000000;
  assert Studio.correct(0xff304050,3,6,5,false)==0xff304050;
  File dir=Files.createTempDirectory("or26").toFile();
  try{
   for(int i=0;i<14;i++)Studio.save(dir,a,1700000000000L+i);
   File[] entries=Studio.list(dir);assert entries.length==12;
   assert entries[0].getName().startsWith("1700000000013-");
   byte[] b=Studio.read(entries[0]);assert Arrays.equals(a,b);
   assert Arrays.equals(new Photo().encode(a),new Photo().encode(b));
   try(RandomAccessFile f=new RandomAccessFile(entries[0],"rw")){f.seek(22);f.write(123);}
   try{Studio.read(entries[0]);throw new AssertionError();}catch(IOException expected){}
   a[0]=(byte)0xff;
   try{Studio.preview(a,Photo.palette);throw new AssertionError();}catch(IllegalArgumentException expected){}
  }finally{for(File f:dir.listFiles())f.delete();dir.delete();}
  System.out.println("Preview separation, all 6 chart colours, scene selection, tone, archive limit, exact resend and corruption checks passed");
 }
}
