// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.lang.reflect.*;
import java.util.Arrays;
/** Check exact source keys and collisions, including separate palette/route instances. */
final class IdealPaleVividCacheCheck{
 private static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
 private static int slot(int c){int h=c*0x9e3779b9;h^=h>>>16;return h&16383;}
 public static void main(String[]args)throws Exception{
  Class<?>type=Class.forName("org.openreflection.handoff.IdealCoolKnit$PaleSourceCache");
  Constructor<?>ctor=type.getDeclaredConstructor();ctor.setAccessible(true);
  Method index=type.getDeclaredMethod("index",int.class,Panel.class,int[][].class,int.class);index.setAccessible(true);
  Field targets=type.getDeclaredField("targets"),values=type.getDeclaredField("values");
  targets.setAccessible(true);values.setAccessible(true);
  int[] seen=new int[16384];Arrays.fill(seen,0);
  int first=0,collision=0;
  for(int c=0xff000001;c!=0xff040000;c++)if(seen[slot(c)]!=0){first=seen[slot(c)];collision=c;break;}else seen[slot(c)]=c;
  require(first!=0&&collision!=0&&first!=collision,"collision fixture");
  Panel ideal=Skipper.ideal();int[][]pal=new int[6][3];for(int i=0;i<6;i++)for(int k=0;k<3;k++)pal[i][k]=ideal.component(i,k);
  for(int route=1;route<=3;route++){
   Object memo=ctor.newInstance(),fresh=ctor.newInstance();
   int[] sequence={first,first,collision,collision,first,0xffadbedf,0xffe4cecf,0xff90adce,first,collision};
   for(int c:sequence){
    int a=(Integer)index.invoke(memo,c,ideal,pal,route),b=(Integer)index.invoke(fresh,c,ideal,pal,route);
    require(a==b,"slot");
    require(((int[])targets.get(memo))[a]==((int[])targets.get(fresh))[b],"target");
    float[]v=(float[])values.get(memo),w=(float[])values.get(fresh);
    for(int k=0;k<10;k++)require(Float.floatToIntBits(v[a*10+k])==Float.floatToIntBits(w[b*10+k]),"mask "+k);
    fresh=ctor.newInstance();
   }
  }
  System.out.println("Exact source cache keys, hits, collision replacement, masks and three independent routes verified.");
 }
}
