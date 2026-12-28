// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;
final class IdealProofContextCheck{
 static void check(boolean x,String m){if(!x)throw new AssertionError(m);}
 static void compare(int[]p,byte[]b,byte[]a){
  IdealProofContext proof=new IdealProofContext(p,b,a);
  check(IdealSaturatedBlueBudget.noNewArtifacts(p,b,a)==IdealSaturatedBlueBudget.noNewArtifacts(proof),"artifact decision");
  check(Arrays.equals(IdealMixedInkProof.artifacts(p,b),proof.beforeMixed())&&Arrays.equals(IdealMixedInkProof.artifacts(p,a),proof.afterMixed()),"artifact count");
  String pastel=IdealPastelHueProof.rejection(p,b,a),mixed=IdealMixedInkProof.rejection(p,b,a);
  check(Objects.equals(pastel,IdealPastelHueProof.rejection(proof)),"pastel decision");
  check(Objects.equals(mixed,IdealMixedInkProof.rejection(proof)),"mixed decision");
  int w=FrameTools.width(p),h=p.length/w;ProofScore.Prepared pp=new ProofScore.Prepared(p,w,0,0,w,h);int[]d=new int[p.length];
  double[]x=ProofScore.autoMetrics(pp,b,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,d),y=ProofScore.autoMetrics(pp,a,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,d);
  check(Arrays.equals(x,proof.scores()[0])&&Arrays.equals(y,proof.scores()[1]),"exact metrics");
  check(Objects.equals(mixed,IdealMixedInkProof.rejection(proof))&&Objects.equals(pastel,IdealPastelHueProof.rejection(proof)),"order and repeat parity");
 }
 public static void main(String[]args){
  Random rng=new Random(267);for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];
  for(int k=0;k<8;k++){byte[]b=new byte[p.length/2],a=new byte[b.length];for(int i=0;i<p.length;i++){p[i]=0xff000000|rng.nextInt(1<<24);IdealMoonlitCoverage.put(b,i,rng.nextInt(6));IdealMoonlitCoverage.put(a,i,rng.nextInt(6));}compare(p,b,a);}}
  System.out.println("16 randomized exact proof parity cases passed, including cached metric bit equality and rejection order.");
 }
}
