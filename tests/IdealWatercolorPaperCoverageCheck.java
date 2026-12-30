// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealWatercolorPaperCoverageCheck {
 static void check(boolean ok,String label){if(!ok)throw new AssertionError(label);}
 static int[] counts(byte[]raw,int n){int[]a=new int[6];for(int i=0;i<n;i++)a[Vision.ink(raw,i)]++;return a;}
 public static void main(String[]args){
  for(int w:new int[]{120,300}){
   int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[p.length/2],d=b.clone();
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,t=(x+y)%3;
    p[i]=x<w/3?Ultra.rgb(207+t,226+t,233+t):x<2*w/3?Ultra.rgb(215+t,230+t,209+t):Ultra.rgb(232+t,224+t,210+t);
    IdealMoonlitCoverage.put(b,i,t);IdealMoonlitCoverage.put(d,i,(t+3)%6);
   }
   check(IdealWatercolorPaperCoverage.accepts(IdealSamples.read(p,w,h)),"bright muted cyan/green gate");
   int[]src=p.clone();byte[]old=b.clone(),donor=d.clone(),held=IdealWatercolorPaperCoverage.preserve(p,b,d);
   check(Arrays.equals(src,p)&&Arrays.equals(old,b)&&Arrays.equals(donor,d),"immutable inputs");
   for(int y=0;y<h;y++)for(int x=0;x<w;x++)if(x<2||x>=w-2||y<2||y>=h-2)check(Vision.ink(held,y*w+x)==Vision.ink(b,y*w+x),"protected border");
   for(int radius:new int[]{1,2}){
    byte[]before=held.clone(),out=IdealWatercolorPaperCoverage.exchange(p,held,radius,30);
    check(Arrays.equals(before,held),"exchange immutable");
    check(Arrays.equals(counts(out,p.length),counts(held,p.length)),"physical six-ink mass conserved");
    check(Arrays.equals(out,IdealWatercolorPaperCoverage.exchange(p,held,radius,30)),"exchange deterministic");
    for(int i=0;i<p.length;i++){int c=p[i],a=Vision.ink(held,i),z=Vision.ink(out,i);
     check((IdealAuroraCoverage.badMixed(c,z)&~IdealAuroraCoverage.badMixed(c,a))==0,"no new mixed artifact");
     check((IdealAuroraCoverage.badPastel(c,z)&~IdealAuroraCoverage.badPastel(c,a))==0,"no new pastel artifact");}
   }
   check(!IdealWatercolorPaperCoverage.improved(p,b,b.clone()),"identity rejected");
   Arrays.fill(p,0xffc0c0c0);check(!IdealWatercolorPaperCoverage.accepts(IdealSamples.read(p,w,h)),"neutral excluded");
   Arrays.fill(p,0xff204070);check(!IdealWatercolorPaperCoverage.accepts(IdealSamples.read(p,w,h)),"dark excluded");
  }
  System.out.println("Watercolor gate, ink-conserving local exchange, artifact and edge protection verified.");
 }
}
