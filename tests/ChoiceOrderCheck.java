package org.openreflection.handoff;
import java.util.*;
class ChoiceOrderCheck {
 public static void main(String[] args){
  for(int t=0;t<EditorTabs.NAMES.length;t++)assert ChoiceOrder.rail[ChoiceOrder.position(t)]==t;
  assert ChoiceOrder.rail[9]==EditorTabs.ADVANCED;
  Map<String,Object> prefs=new HashMap<>();
  List<String> names=new ArrayList<>(Arrays.asList("Sakura","Atkinson","Stucki","Bayer 8 × 8","Honeycomb","Floyd–Steinberg","Profile","No Dithering","Sierra-3 RGB"));
  prefs.put(ChoiceOrder.countKey(4,"Sakura"),999);
  names.sort(ChoiceOrder.byUse(4,prefs));
  assert names.subList(0,5).equals(Arrays.asList(Render.modes[0],Render.modes[2],Render.modes[4],Render.modes[3],Paper.names[0]));
  prefs.put(ChoiceOrder.pinKey(4,"Honeycomb"),true);
  names.sort(ChoiceOrder.byUse(4,prefs));
  assert names.get(0).equals("Honeycomb")&&names.get(1).equals(Render.modes[0]);
  prefs.put(ChoiceOrder.countKey(1,"Manga"),10);
  assert ChoiceOrder.byUse(1,prefs).compare("Manga","Default")<0;
  assert ChoiceOrder.byUse(4,prefs).compare("Bayer 8 × 8","Honeycomb")>0;
  System.out.println("Rail, web mention order, other local counts and pin priority passed");
 }
}
