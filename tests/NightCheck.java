package org.openreflection.handoff;
import java.util.*;
class NightCheck {
 static int blues(int[] p,int start){
  int count=0;
  for(int y=200;y<400;y++)for(int x=start;x<start+200;x++)if(p[y*1200+x]==Photo.palette[4])count++;
  return count;
 }
 public static void main(String[] args){
  int[] p=new int[1920000];Arrays.fill(p,0xff9fa7ac);
  for(int y=100;y<900;y++)Arrays.fill(p,1200*y+300,1200*y+900,0xffedba98);
  for(int y=180;y<450;y++)Arrays.fill(p,1200*y+650,1200*y+870,-1);
  int pupil=300*1200+775;
  for(int j=-7;j<=7;j++)Arrays.fill(p,pupil+j*1200-7,pupil+j*1200+8,0xff101010);
  p[pupil]=-1;
  int neutral=500*1200+550;p[neutral]=0xffaaaaaa;
  Profile.NIGHT.prepare(p,10,10,1190,1590,0,0);
  assert p[0]==0xff9fa7ac&&p[pupil]==-1&&p[pupil-1]==0xff000000;
  assert Cartoon.distance(p[neutral],0xff818181)<9;
  int face=p[300*1200+450],eye=p[300*1200+680];
  assert Cartoon.spread(face>>16&255,face>>8&255,face&255)<12;
  assert (eye&255)-(eye>>16&255)>90;
  Look v=new Look();v.profile=Profile.NIGHT;
  Look t=new Look();Look.restore(t,Look.encodeLook(v),new Panel[6]);assert t.profile==Profile.NIGHT;
  byte[] raw=t.renderColor(p,new Panel[6],Studio.PAPER);
  assert Arrays.equals(p,Studio.preview(raw,Photo.palette));
  int bg=blues(p,50),skin=blues(p,400),white=blues(p,660);
  System.out.println("Night blue counts per 40000 background, skin, eye: "+bg+" "+skin+" "+white);
  assert bg>skin+2000&&white>skin+2000;
  assert p[pupil]==-1&&p[pupil-1]==0xff000000;
 }
}
