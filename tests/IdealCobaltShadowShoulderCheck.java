// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCobaltShadowShoulderCheck {
 static void check(boolean ok,String m){if(!ok)throw new AssertionError(m);}
 public static void main(String[]args){
  int w=120,h=160,n=w*h;int[]p=new int[n];
  for(int i=0;i<n;i++){int x=i%w;p[i]=x<78?Ultra.rgb(24,35,130):x<96?Ultra.rgb(24,50,88):Ultra.rgb(45,70,150);}
  IdealSamples s=IdealSamples.read(p,w,h);
  check(IdealCobaltShadowShoulder.accepts(s),"dark cobalt scene with limited cyan");
  check(!IdealBlueNightConservation.accepts(s)&&!IdealPaleCyanConservation.accepts(s)&&!IdealCobaltWaterConservation.accepts(s)&&!IdealBlueShadowGradient.accepts(s),"disjoint existing routes");
  Arrays.fill(p,Ultra.rgb(24,50,88));check(!IdealCobaltShadowShoulder.accepts(IdealSamples.read(p,w,h)),"strong cyan is a separate route");
  Arrays.fill(p,Ultra.rgb(200,160,130));check(!IdealCobaltShadowShoulder.accepts(IdealSamples.read(p,w,h)),"warm material excluded");
  check(!IdealCobaltShadowShoulder.accepts(null),"null excluded");
  byte[]b=new byte[n/2];for(int i=0;i<n;i++){p[i]=Ultra.rgb(18+i%20,25+i%30,80+i%70);IdealMoonlitCoverage.put(b,i,i%3==0?1:4);}
  int[]p0=p.clone();byte[]b0=b.clone();byte[]d=IdealCobaltShadowShoulder.secondary(p,b);
  check(Arrays.equals(d,IdealCobaltShadowShoulder.secondary(p,b)),"deterministic shoulder");
  check(Arrays.equals(p,p0)&&Arrays.equals(b,b0),"inputs immutable");
  for(int i=0;i<n;i++)if(Quality.luma(p[i])<64)check(Vision.ink(d,i)!=1,"dark paper-white specks removed");
  check(!IdealCobaltShadowShoulder.improved(p,b,b),"identical candidate not accepted");
  System.out.println("Cobalt shoulder gate, deterministic fallback, opposing-paper guard and parent immutability verified.");
 }
}
