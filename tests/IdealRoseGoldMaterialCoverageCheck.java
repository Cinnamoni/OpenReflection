// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealRoseGoldMaterialCoverageCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<36?Ultra.rgb(220,150,40):x<66?Ultra.rgb(210,100,160):x<108?Ultra.rgb(220,215,210):Ultra.rgb(40,55,90);}
  check(IdealRoseGoldMaterialCoverage.accepts(IdealSamples.read(p,w,h)),"mixed red rose/gold with pale material and limited cool shadows");
  Arrays.fill(p,Ultra.rgb(220,215,210));check(!IdealRoseGoldMaterialCoverage.accepts(IdealSamples.read(p,w,h)),"plain paper excluded");
  Arrays.fill(p,Ultra.rgb(40,55,90));check(!IdealRoseGoldMaterialCoverage.accepts(IdealSamples.read(p,w,h)),"predominantly dark blue scene excluded");
  check(!IdealRoseGoldMaterialCoverage.accepts(null),"null excluded");
  Arrays.fill(p,Ultra.rgb(220,150,40));byte[]base=new byte[n/2],donor=new byte[n/2];
  for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,0);IdealMoonlitCoverage.put(donor,i,3);}
  int j=60*w+60;p[j]=Ultra.rgb(220,215,210);int k=40*w+40;p[k]=Ultra.rgb(40,55,90);
  int[]old=p.clone();byte[]ob=base.clone(),od=donor.clone();byte[]a=IdealRoseGoldMaterialCoverage.retainMaterials(p,base,donor);
  check(Vision.ink(a,j)==0&&Vision.ink(a,j-2)==0&&Vision.ink(a,j+2*w+2)==0,"pale material and full two-pixel neighbourhood retained");
  check(Vision.ink(a,j+3)==3&&Vision.ink(a,j+3*w)==3,"surrounding warm material available");
  check(Vision.ink(a,k)==0&&Vision.ink(a,k+1)==3,"saturated cool shadow retained without excluding its warm neighbour");
  check(Arrays.equals(old,p)&&Arrays.equals(ob,base)&&Arrays.equals(od,donor),"pure mask preserves inputs");
  check(!IdealBrightCelShadowCoverage.proof(p,base,base)&&!IdealBrightCelShadowCoverage.improves(p,base,base),"unchanged is never accepted as gain");
  System.out.println("Rose/gold material coverage: source gate, cool shadow and pale shading retention, pure mask, unchanged fallback pass.");
 }
}
