package org.openreflection.handoff;
class PickerCheck {
 public static void main(String[] args){
  for(Profile p:Profile.values())assert !Picker.group(1,p.title).isEmpty();
  assert Picker.group(1,"Orchid").equals("Specialty");
  assert Picker.group(1,"Lab errRGB full").equals("Colour models");
  assert Picker.group(4,"Sierra-3 RGB").equals("Diffusion");
  assert Picker.group(4,"Sakura").equals("Patterns");
  assert Picker.group(4,"Tetrahedral").equals("Ordered");
  assert Picker.match(Picker.clean("Bayer 16 × 16"),"16x16 bayer");
  assert Picker.match(Picker.clean("Floyd–Steinberg"),"floyd-steinberg");
  assert Picker.match(Picker.clean("Sakura "+OptionGuide.description(4,"Sakura")),"blossom");
  assert !Picker.match(Picker.clean("Sakura"),"honeycomb");
  System.out.println("Picker categories, punctuation and description search passed");
 }
}
