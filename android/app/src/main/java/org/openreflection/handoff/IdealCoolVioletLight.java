// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Extend the proven violet shadow field to cool blue/violet illuminated
 * materials with little rose warmth. Preserve the complete older render
 * on any artifact, material, structure, or actual paper-score rejection.
 * The distinct source gate avoids applying the existing rose-rich field twice. */
final class IdealCoolVioletLight {
 private IdealCoolVioletLight(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.dark>=20*n&&100L*s.dark<=65*n&&100L*s.violet>=15*n&&100L*s.blue>=45*n
    &&100L*s.gold<=5*n&&100L*s.warmDark<=3*n&&100L*s.green<=8*n&&100L*s.bright<=40*n&&100L*s.rose<15*n;
 }
 static byte[] select(int[] pixels,IdealYellowFeedback.Pass parent){
  return IdealVioletShadowField.select(pixels,parent);
 }
}
