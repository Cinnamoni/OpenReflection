package org.openreflection.handoff;
import java.io.*;
import java.util.Arrays;
class ProfileCheck {
 public static void main(String[] args)throws Exception {
  Panel[] panels=new Panel[3];
  int[] base=new int[1920000];
  for(int i=0;i<base.length;i++)base[i]=0xff000000|((i*7349)&0xffffff);
  for(Profile p:Profile.values()){
   int[] a=base.clone(),b=base.clone();
   p.prepare(a,0,0,1200,1600,65,20);
   switch(p){
    case CITY:case SUNSET:case SEA:case SNOW:case MACRO:case FOOD:case WASH:case COMIC:case DOCUMENT:case NEON:case ORCHID:case KUWAHARA:Subjects.prepare(p,b,0,0,1200,1600,65,20);break;
    case NIGHT:Night.prepare(b,0,0,1200,1600,65,20);break;
    case PAINTING:Quality.enhance(b,0,0,1200,1600,32,40);break;
    case ANIME:Cartoon.prepare(b);Quality.enhance(b,0,0,1200,1600,32,6,true);break;
    case PEOPLE:case NATURE:Scene.prepare(b,0,0,1200,1600,65,20,p==Profile.PEOPLE);break;
    default:Quality.enhance(b,0,0,1200,1600,65,20);
   }
   assert Arrays.equals(a,b);
   if(p==Profile.MANGA){
    byte[] raw=p.raster(a,panels,0,true,100,90);
    for(byte n:raw)assert (n&0xee)==0;
    System.out.println("Manga monochrome output passed");continue;
   }
   assert Arrays.equals(p.raster(a.clone(),panels,4,false,100,p.edges),Render.raster(b.clone(),4,100,p.edges));
   for(int j=0;j<=1;j++){
    panels[0]=null;
    if(j==1)panels[0]=OpenInk.tables(null)[0];
    int e=p==Profile.STANDARD&&j==1?0:p.edges;
    byte[] expected=p==Profile.KUWAHARA?Kuwahara.render(b.clone(),panels[0],100):p.full()?FullPalette.render(b.clone(),p,panels[0],100):p==Profile.ORCHID?Orchid.raster(b.clone(),panels[0],100):p==Profile.ANIME?Cartoon.raster(b.clone(),panels[0],100,e):
     p==Profile.STANDARD?(j==1?panels[0].raster(b.clone(),100,e):Render.raster(b.clone(),0,100,e)):
     Scene.raster(b.clone(),panels[0],100,e);
    assert Arrays.equals(expected,p.raster(a.clone(),panels,j==1?6:0,true,100,e));
   }
   System.out.println(p.title+" auto equivalence and manual override passed");
  }
 }
}
