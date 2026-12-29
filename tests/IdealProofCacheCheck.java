// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Exact memoization smoke test; no sharing across source/candidate contexts. */
final class IdealProofCacheCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[p.length/2],a=b.clone(),d=b.clone();
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x;int R=(x*3+y)%256,G=(x+y*2)%256,B=(x*2+y*3)%256;p[i]=Ultra.rgb(R,G,B);IdealMoonlitCoverage.put(b,i,(x+y)%6);IdealMoonlitCoverage.put(a,i,(x*2+y)%6);IdealMoonlitCoverage.put(d,i,(x+y*2)%6);}
 IdealProofContext c=new IdealProofContext(p,b,a),e=new IdealProofContext(p,b,d);
 check(c.beforePastel()==c.beforePastel()&&c.afterPastel()==c.afterPastel(),"pastel counts reused");
 check(c.beforeMixedMaterial()==c.beforeMixedMaterial()&&c.afterMixedMaterial()==c.afterMixedMaterial(),"mixed summaries reused");
 check(c.beforePastelMaterial()==c.beforePastelMaterial()&&c.afterPastelMaterial()==c.afterPastelMaterial(),"pastel summaries reused");
 check(Arrays.equals(c.afterPastel(),IdealPastelHueProof.artifacts(p,a)),"pastel counts exact");
 check(Arrays.deepEquals(c.beforeMixedMaterial(),IdealMixedInkProof.material(p,b))&&Arrays.deepEquals(c.afterMixedMaterial(),IdealMixedInkProof.material(p,a)),"mixed material exact");
 check(Arrays.deepEquals(c.beforePastelMaterial(),IdealPastelHueProof.material(p,b))&&Arrays.deepEquals(c.afterPastelMaterial(),IdealPastelHueProof.material(p,a)),"pastel material exact");
 check(c.afterPastelMaterial()!=e.afterPastelMaterial(),"candidate-local memo");
 check(Arrays.deepEquals(e.afterMixedMaterial(),IdealMixedInkProof.material(p,d)),"other candidate independent");
 check(java.util.Objects.equals(IdealPastelHueProof.rejection(p,b,a),IdealPastelHueProof.rejection(c)),"pastel decision exact");
 check(java.util.Objects.equals(IdealMixedInkProof.rejection(p,b,a),IdealMixedInkProof.rejection(c)),"mixed decision exact");
 }System.out.println("Proof cache: exact values, decisions, and candidate-local reuse verified.");}
}
