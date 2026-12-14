package org.openreflection.handoff;
import java.util.*;
class TextureCheck {
 public static void main(String[] args){
  Look v=new Look();Look.frameDefault(v,false);
  String old=Look.encodeLook(v);
  int[] src=new int[1920000];Arrays.fill(src,0xff999999);src[12000]=-1;src[12001]=0xff000000;
  Panel[] panels=new Panel[6];Set<Integer> signatures=new HashSet<>();
  for(int i=0;i<Texture.names.length;i++){
   v.texture=i;v.textureAmount=72;
   assert !OptionGuide.description(EditorTabs.TEXTURE,Texture.names[i]).isEmpty();
   Look t=new Look();Look.restore(t,Look.encodeLook(v),panels);
   assert t.texture==i&&(i==0||t.textureAmount==72);
   int[] a=src.clone(),b=src.clone();
   Texture.apply(a,t,0,10,1199,1600);Texture.apply(b,v,0,10,1199,1600);
   assert Arrays.equals(a,b)&&Arrays.equals(a,src)==(i==0);
   assert a[12000]==-1&&a[12001]==0xff000000&&a[11000]==src[11000]&&a[a.length-1]==src[src.length-1];
   int[] untouched=src.clone();t.textureAmount=0;Texture.apply(untouched,t,0,0,1200,1600);assert Arrays.equals(src,untouched);
   byte[] raw=v.renderColor(a,panels,Studio.PAPER);
   assert signatures.add(Arrays.hashCode(raw));
   assert Arrays.equals(a,Studio.preview(raw,Photo.palette));
   Look.restore(t,old,panels);assert t.texture==0&&Look.encodeLook(t).equals(old);
  }
  Look.frameDefault(v,true);assert v.texture==0;
  System.out.println("Seven texture modes, Off, reset, presets, repeatability and full frame output passed");
 }
}
