package org.openreflection.handoff;
import java.util.*;

final class ChoiceOrder {
 static final int[] rail={0,1,4,5,3,2,7,8,6,9};
 static int position(int tab){
  for(int i=0;i<rail.length;i++)if(rail[i]==tab)return i;
  return 0;
 }
 static String countKey(int tab,String name){return "uses61."+tab+"."+name;}
 static String pinKey(int tab,String name){return "pin60."+tab+"."+name;}
 static List<String> starter(int tab){
  switch(tab){
   case 1:return Arrays.asList("Default","Anime","People","Nature","Orchid","Manga","Standard","Painting","Lab errRGB full","Lab full","RGB full");
   // One representative per leading family. See DITHER-RANKING.md.
   case 4:return Arrays.asList("Floyd–Steinberg","Atkinson","Bayer 8 × 8","Stucki","Sierra-3 RGB",
    "No Dithering","Halftone","Profile","Default","Bayer 4 × 4","Bayer 16 × 16","Bayer Rotated",
    "Serpentine","Sierra-3 Lab","Sierra-3 Chroma","OKLab","Tetrahedral","Gradient","Pure 6",
    "Dot Tone","Stippling","Checkerboard 50%","Pocket 1-bit","Honeycomb","Star Tone","Sakura");
   case 5:return Arrays.asList("Standard","Portrait Soft","Landscape","Cel Colour","Pastel Wash","Night Glow","OFF");
   case 2:return Arrays.asList("Natural","Vivid","Pastel","Amber","Noir");
   default:return Collections.emptyList();
  }
 }
 static Comparator<String> byUse(int tab,Map<String,?> snapshot){
  List<String> order=starter(tab);
  return Comparator.<String>comparingInt(n->Boolean.TRUE.equals(snapshot.get(pinKey(tab,n)))?0:1)
   .thenComparingInt(n->{if(tab==4)return 0;Object v=snapshot.get(countKey(tab,n));return v instanceof Integer?-(Integer)v:0;})
   .thenComparingInt(n->{int i=order.indexOf(n);return i<0?Integer.MAX_VALUE:i;});
 }
}
