// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealGoldenNightPlateauCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)p[y*w+x]=x<42?Ultra.rgb(60,45,30):x<72?Ultra.rgb(130,72,60):x<84?Ultra.rgb(165,125,85):x<110?Ultra.rgb(235,205,165):Ultra.rgb(120,120,120);
  check(IdealGoldenNightPlateauCoverage.accepts(IdealSamples.read(p,w,h)),"warm night with gold lighting");
  byte[]b=new byte[n/2],d=new byte[n/2];for(int i=0;i<n;i++){IdealMoonlitCoverage.put(b,i,i%2);IdealMoonlitCoverage.put(d,i,1);}
  for(int i=0;i<n;i++){int v=80+((i%w)%4)*8;p[i]=Ultra.rgb(v,v,v);}
  check(Arrays.equals(IdealGoldenNightPlateauCoverage.repair(p,b,d),b),"restore neutral gradients without uniform collapse");
  Arrays.fill(p,Ultra.rgb(30,45,85));for(int i=0;i<n;i++){IdealMoonlitCoverage.put(b,i,4);IdealMoonlitCoverage.put(d,i,3);}
  check(Arrays.equals(IdealGoldenNightPlateauCoverage.preserve(p,b,d),b),"cool shadow red guard");
  check(!IdealGoldenNightPlateauCoverage.accepts(IdealSamples.read(p,w,h)),"exclude cool shadows");
  Arrays.fill(p,Ultra.rgb(183,174,151));for(int i=0;i<n;i++){IdealMoonlitCoverage.put(b,i,i%2);IdealMoonlitCoverage.put(d,i,1);}
  check(Arrays.equals(IdealGoldenNightPlateauCoverage.preserveTaupe(p,b,d),b),"preserve fine warm-neutral cloth texture");
  Arrays.fill(p,Ultra.rgb(190,125,96));check(Arrays.equals(IdealGoldenNightPlateauCoverage.preserveTaupe(p,b,d),d),"do not mask peach skin");
  double[][]old=new double[6][10],now=new double[6][10];old[3][4]=old[3][8]=n/2;old[3][5]=1;old[5][4]=8;now[5][4]=10;old[0][8]=20;now[0][8]=22;now[5][5]=90;
  boolean[]rollback=IdealGoldenNightPlateauCoverage.rollbackFamilies(old,now,n);
  check(rollback[4]&&rollback[8]&&!rollback[5]&&!rollback[0],"meaningful family rollback only");
  Arrays.fill(p,Ultra.rgb(235,235,235));check(!IdealGoldenNightPlateauCoverage.accepts(IdealSamples.read(p,w,h)),"exclude blank paper");
  check(!IdealGoldenNightPlateauCoverage.accepts(null),"null gate");
  System.out.println("Golden night gate, neutral plateau, taupe, colour family and cool-red guards passed.");
 }
}
