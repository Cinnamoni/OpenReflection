// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** A single immutable-input candidate proof. Compute the same exact mixed-ink
 * counts, material summaries, and paper-score pair at most once during this proof's lifetime.
 * Never share a context across renders or candidates. */
final class IdealProofContext{
 final int[] source;final byte[] baseline,candidate;
 private int[] beforeMixed,afterMixed,beforePastel,afterPastel;
 private double[][] beforeMixedMaterial,afterMixedMaterial,beforePastelMaterial,afterPastelMaterial;
 private double[][] scores;
 IdealProofContext(int[]source,byte[]baseline,byte[]candidate){
  this.source=source;this.baseline=baseline;this.candidate=candidate;
 }
 int[] beforeMixed(){if(beforeMixed==null)beforeMixed=IdealMixedInkProof.artifacts(source,baseline);return beforeMixed;}
 int[] afterMixed(){if(afterMixed==null)afterMixed=IdealMixedInkProof.artifacts(source,candidate);return afterMixed;}
 int[] beforePastel(){if(beforePastel==null)beforePastel=IdealPastelHueProof.artifacts(source,baseline);return beforePastel;}
 int[] afterPastel(){if(afterPastel==null)afterPastel=IdealPastelHueProof.artifacts(source,candidate);return afterPastel;}
 double[][] beforeMixedMaterial(){if(beforeMixedMaterial==null)beforeMixedMaterial=IdealMixedInkProof.material(source,baseline);return beforeMixedMaterial;}
 double[][] afterMixedMaterial(){if(afterMixedMaterial==null)afterMixedMaterial=IdealMixedInkProof.material(source,candidate);return afterMixedMaterial;}
 double[][] beforePastelMaterial(){if(beforePastelMaterial==null)beforePastelMaterial=IdealPastelHueProof.material(source,baseline);return beforePastelMaterial;}
 double[][] afterPastelMaterial(){if(afterPastelMaterial==null)afterPastelMaterial=IdealPastelHueProof.material(source,candidate);return afterPastelMaterial;}
 double[][] scores(){
  if(scores==null){
   int w=FrameTools.width(source),h=source.length/w;
   ProofScore.Prepared pp=new ProofScore.Prepared(source,w,0,0,w,h);int[]display=new int[source.length];
   double[]x=ProofScore.autoMetrics(pp,baseline,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display),y=ProofScore.autoMetrics(pp,candidate,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
   scores=new double[][]{x,y};
  }
  return scores;
 }
}
