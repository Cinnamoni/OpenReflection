// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Strongly blue daylight drawings can have a few dark cobalt outlines
 * which need the same guarded physical blue-black coverage as night scenes.
 * Keep the parent when the full colour and detail proof rejects a proposal. */
final class IdealBrightBlueShadowCoverage {
 private IdealBrightBlueShadowCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.blue>=80*n&&100L*s.cyan>=15*n&&100L*s.cyan<=55*n
    &&100L*s.bright>=25*n&&100L*s.bright<=65*n&&100L*s.dark<=20*n
    &&100L*s.muted<=32*n&&100L*s.deep<=5*n&&100L*s.skin<=4*n
    &&100L*s.gold<=6*n&&100L*s.green<=2*n&&100L*s.red<=8*n;
 }
 static byte[] choose(int[]p,byte[]base){
  byte[] a=IdealCobaltShadowShoulder.choose(p,base);
  return a!=base&&IdealBrightCelShadowCoverage.improves(p,base,a)?a:base;
 }
}
