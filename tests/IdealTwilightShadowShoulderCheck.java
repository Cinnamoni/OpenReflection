// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealTwilightShadowShoulderCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%100;p[i]=x<23?Ultra.rgb(12,16,35):x<70?Ultra.rgb(85,100,180):x<85?Ultra.rgb(165,92,170):Ultra.rgb(235,220,230);}
  check(IdealTwilightShadowShoulder.accepts(IdealSamples.read(p,w,h)),"blue violet twilight gate");
  Arrays.fill(p,Ultra.rgb(85,100,180));check(!IdealTwilightShadowShoulder.accepts(IdealSamples.read(p,w,h)),"uniform blue excluded");
  check(!IdealTwilightShadowShoulder.accepts(null),"null excluded");
  int c=Ultra.rgb(12,16,35);check(Quality.luma(IdealTwilightShadowShoulder.adjusted(c))>Quality.luma(c),"shadow shoulder lifts");
  int bright=Ultra.rgb(180,170,220);check(IdealTwilightShadowShoulder.adjusted(bright)==bright,"bright sky exact");
  for(int i=0;i<n;i++)p[i]=i%w<40?bright:c;
  byte[]base=new byte[n/2],donor=new byte[n/2];for(int i=0;i<n;i++){IdealMoonlitCoverage.put(base,i,3);IdealMoonlitCoverage.put(donor,i,4);}
  byte[]b=base.clone(),d=donor.clone();int[]src=p.clone();byte[]a=IdealTwilightShadowShoulder.mask(p,base,donor);
  for(int i=0;i<n;i++)check(Vision.ink(a,i)==(i%w<40?3:4),"sky remains exact");
  check(Arrays.equals(p,src)&&Arrays.equals(base,b)&&Arrays.equals(donor,d),"immutable inputs");
  check(IdealTwilightShadowShoulder.needsCoverage(p,base),"opposing shadow red triggers");
  Arrays.fill(donor,(byte)0x11);check(Arrays.equals(IdealTwilightShadowShoulder.mask(p,base,donor),base),"new dark-white forbidden");
  Arrays.fill(base,(byte)0x44);check(!IdealTwilightShadowShoulder.needsCoverage(p,base),"clean blue skips");
  check(IdealTwilightShadowShoulder.choose(p,base)==base,"clean exact return");
  System.out.println("Twilight source gate, shadow shoulder, exact bright sky and dark-white rejection passed.");
 }
}
