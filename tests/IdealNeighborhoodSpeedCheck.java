// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
import java.util.Random;
/** Exact source predicates and zero-radius neighborhood shortcuts. */
final class IdealNeighborhoodSpeedCheck {
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){
  for(int rgb=0;rgb<0x1000000;rgb++){
   int c=0xff000000|rgb,m=0,p=0;
   for(int z=0;z<6;z++){m|=IdealAuroraCoverage.badMixed(c,z);p|=IdealAuroraCoverage.badPastel(c,z);}
   if(m!=IdealAuroraCoverage.zoneMixed(c)||p!=IdealAuroraCoverage.zonePastel(c))throw new AssertionError("mask "+rgb);
  }
  Random random=new Random(338);
  for(int w:new int[]{120,150,300})for(int type=0;type<2;type++){
   int[]p=new int[w*w*4/3];byte[]b=new byte[p.length/2],d=b.clone();
   for(int i=0;i<p.length;i++){int x=i%w,y=i/w;p[i]=type==0?0xff000000|random.nextInt(1<<24):Ultra.rgb((x*3+y)%256,(x+y*2)%256,(x*2+y*3)%256);IdealMoonlitCoverage.put(b,i,random.nextInt(6));IdealMoonlitCoverage.put(d,i,random.nextInt(6));}
   for(int mode=0;mode<4;mode++){
    boolean[]m=IdealGoldRoseCoverage.bad(IdealMixedInkProof.material(p,b),IdealMixedInkProof.material(p,d),true,p.length,.9f);
    boolean[]n=IdealGoldRoseCoverage.bad(IdealPastelHueProof.material(p,b),IdealPastelHueProof.material(p,d),false,p.length,.9f);
    boolean shade=IdealNightFloor.rejection(p,b,d)!=null;byte[]expected=d.clone();
    for(int i=0;i<p.length;i++){int c=p[i],f=IdealMixedInkProof.family(c),pf=IdealPastelHueProof.family(c);
     if((mode!=1&&m[f])||(mode!=2&&n[pf])||shade&&Quality.luma(c)<110)IdealMoonlitCoverage.put(expected,i,Vision.ink(b,i));
    }
    check(Arrays.equals(expected,IdealAuroraCoverage.familyHold(p,b,d,0,mode,.9f)),"radius-zero phase");
   }
  }
  System.out.println("16,777,216 exact RGB artifact unions and 24 zero-radius synthetic phase cases verified.");
 }
}
