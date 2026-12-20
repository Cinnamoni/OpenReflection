package org.openreflection.handoff;
class GuideCheck {
 static void verify(int tab,String name){
  String text=OptionGuide.description(tab,name);
  assert text.length()>6&&text.length()<100:name;
 }
 public static void main(String[] args){
  for(Profile p:Profile.values())verify(1,p.title);
  for(String n:Pixel.filters)verify(2,n);
  for(String n:Paper.names)verify(4,n);
  for(String n:new String[]{"Profile","Dot Tone","Bayer 16 × 16","Bayer 8 × 8","No Dithering","Pure 6","Default","Serpentine","Floyd–Steinberg","Atkinson","Stucki","OKLab"})verify(4,n);
  for(String n:new String[]{"OFF","Standard","Portrait Soft","Landscape","Cel Colour","Pastel Wash","Night Glow"})verify(5,n);
  System.out.println("Expanded option descriptions passed");
 }
}
