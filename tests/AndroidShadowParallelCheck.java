// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
import java.util.concurrent.CancellationException;
/** Native-size independent shadow passes must be byte-identical across worker budgets. */
final class AndroidShadowParallelCheck {
 private static void check(boolean value,String what){if(!value)throw new AssertionError(what);}
 private static final class Result {
  final boolean[] mask;final int[] mapped;
  Result(boolean[] mask,int[] mapped){this.mask=mask;this.mapped=mapped;}
 }
 private static Result apply(int[]src,int[]mapped,int w,boolean rose){
  boolean[]m=SkipperHybrid.shadowInterior(src,w);int[]p=mapped.clone();
  SkipperShadowLift.apply(src,p,w,100,m,rose);return new Result(m,p);
 }
 private static Result serial(int[]src,int[]mapped,int w,boolean rose){
  Result[]r={null};
  // Nested range work uses serial execution, even at native size.
  RenderWorkers.ranges(2,960000,(first,last)->{if(first==0)r[0]=apply(src,mapped,w,rose);});
  return r[0];
 }
 private static void compare(Result a,Result b,String tag){
  check(Arrays.equals(a.mask,b.mask),tag+" mask");
  check(Arrays.equals(a.mapped,b.mapped),tag+" shadow lift");
 }
 public static void main(String[]args){
  for(int w:new int[]{600,1200}){
   int h=w*4/3;int[]src=new int[w*h],mapped=new int[w*h];
   int[]colors={0xff2a3030,0xff60462c,0xff523446,0xff324862,0xff444044,0xff2a492c,0xff716750,0xffaca28a};
   for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    int i=y*w+x,c=colors[(x*8/w+y*5/h)%colors.length],v=(x*7+y*13)%19;
    int r=Render.clip((c>>16&255)+v),g=Render.clip((c>>8&255)+v),b=Render.clip((c&255)+v);
    src[i]=Ultra.rgb(r,g,b);mapped[i]=Ultra.rgb(r*3/4,g*3/4,b*3/4);
   }
   int[]before=src.clone();RenderWorkers.budget(false);
   for(boolean rose:new boolean[]{false,true}){
    Result ref=serial(src,mapped,w,rose);
    RenderWorkers.budget(false);compare(ref,apply(src,mapped,w,rose),"normal "+w);
    RenderWorkers.budget(true);compare(ref,apply(src,mapped,w,rose),"low "+w);
    RenderWorkers.budget(false);check(Arrays.equals(before,src),"source mutated");
   }
   FrameTools.superseded.set(()->true);
   try{SkipperHybrid.shadowInterior(src,w);throw new AssertionError("ignored cancelled shadow mask");}
   catch(CancellationException expected){}finally{FrameTools.superseded.remove();}
  }
  System.out.println("Android native shadow mask/lift exact in serial, normal and low CPU budgets; cancellation passed.");
 }
}
