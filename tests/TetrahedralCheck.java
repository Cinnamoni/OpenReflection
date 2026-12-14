package org.openreflection.handoff;
import java.util.*;
class TetrahedralCheck {
 public static void main(String[] args)throws Exception{
  int[] w=new int[6];
  for(int c=0;c<=0xffffff;c++){
   Tetrahedral.separate(c,w);
   int total=0,n=0;
   for(int v:w){assert v>=0;total+=v;if(v>0)n++;}
   assert total==255&&n<=4;
   int r=c>>16,g=c>>8&255,b=c&255;
   if(b+Math.abs(r-g)<=255){
    assert w[1]+w[2]+w[3]==r&&w[1]+w[2]+w[5]==g&&w[1]+w[4]==b;
   }else assert w[0]==0&&w[1]==Math.min(r,g);
  }
  Look s=new Look();s.auto=false;s.mode=Tetrahedral.MODE;s.strength=100;
  Panel[] maps={OnceCheck.sentinel()};
  int[] p=new int[19200];
  for(int c:new int[]{0xb08040,0x80b040,0x804080,0x408080,0xff00ff,0x00ffff,0x777777,0,0xffffff,0xff0000,0xffff00,0xff00,0xff}){
   Tetrahedral.separate(c,w);
   Arrays.fill(p,c);
   byte[] raw=s.renderColor(p,maps,Studio.PAPER);
   int[] counts=new int[6];
   for(int y=0;y<16;y++)for(int x=0;x<16;x++){
    int i=y*120+x,k=Tetrahedral.ink(w,ScreenTone.rank(x,y),100);
    assert p[i]==Photo.palette[k]&&((raw[i/2]>>((1-i%2)*4))&15)==Photo.codes[k];
    counts[k]++;
    assert Tetrahedral.ink(w,0,0)==Tetrahedral.ink(w,255,0);
   }
   for(int k=0;k<6;k++)assert Math.abs(counts[k]-w[k]*256./255)<1;
  }
  Look restored=new Look();Look.restore(restored,Look.encodeLook(s),maps);
  assert restored.mode==38&&!restored.auto;
  s.selectTable(0);
  for(byte v:OnceCheck.run(s,maps,false))assert v==0;
  System.out.println("All 16777216 RGB decompositions, tile coverage, packing, calibration and presets passed");
 }
}
