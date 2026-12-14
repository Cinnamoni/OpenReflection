package org.openreflection.handoff;
import java.util.*;
class PureCheck {
 public static void main(String[] args)throws Exception{
  Look v=new Look();v.auto=false;v.mode=Pure.MODE;
  Panel[] tables=new Panel[6];
  int[] p=new int[1920000];
  for(int i=0;i<p.length;i++)p[i]=Photo.palette[i%1200/200];
  int[] original=p.clone();
  byte[] raw=v.renderColor(p,tables,Studio.PAPER);
  assert Arrays.equals(original,p)&&Arrays.equals(p,Studio.preview(raw,Photo.palette));
  Arrays.fill(p,0xffedcfa7);
  for(int y=0;y<1600;y++)p[1200*y+600]=0xff282828;
  int eye=800*1200+480;
  for(int j=-6;j<=6;j++)Arrays.fill(p,eye+1200*j-6,eye+1200*j+7,0xff171717);
  p[eye]=-1;
  v.renderColor(p,tables,Studio.PAPER);
  for(int y=0;y<1600;y++){
   assert p[y*1200+600]==Photo.palette[0];
   assert p[y*1200+599]==p[0]&&p[y*1200+601]==p[0];
  }
  assert p[eye]==-1&&p[eye+1]==Photo.palette[0];
  int[] a=new int[19200];
  for(int i=0;i<a.length;i++)a[i]=Ultra.rgb(i%120*2,i%120*2,i%120*2);
  v.renderColor(a,tables,Studio.PAPER);
  for(int i=1;i<a.length;i++)if(i%120!=0)assert Quality.luma(a[i])>=Quality.luma(a[i-1]);
  Pure low=new Pure(Studio.PAPER,0,false),high=new Pure(Studio.PAPER,100,false);
  boolean differs=false;
  for(int c=0;c<0xffffff;c+=1009)if(low.pick(c,0)!=high.pick(c,0)){differs=true;break;}
  assert differs;
  tables[5]=OnceCheck.sentinel();v.selectTable(5);
  Look saved=new Look();Look.restore(saved,Look.encodeLook(v),tables);
  assert saved.pure()&&saved.selectedTable(tables)==tables[5];
  Arrays.fill(a,0xffaaaaaa);
  for(byte b:saved.renderColor(a,tables,Studio.PAPER))assert b==0;
  v.profile=Profile.MANGA;Arrays.fill(a,0xffff3388);
  for(byte b:v.renderColor(a,tables,Studio.PAPER))assert (b&0xee)==0;
  System.out.println("Pure 6 single pass, palette, gradient, contours, highlights, bias and packing passed");
 }
}
