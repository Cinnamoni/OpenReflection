package org.openreflection.handoff;
import java.util.*;

class SmartImageCheck {
    static int[] p=new int[1200*1600];
    static void check(int c,String profile,String color){
        Arrays.fill(p,c);
        List<Map<String,Object>> choices=SmartImage.suggest(p,0,0,1200,1600,false);
        assert choices.size()==3;
        Map<String,Object> best=choices.get(0);
        assert best.get("profile").equals(profile):best;
        assert best.get("color").equals(color):best;
        assert !best.containsKey("Text protection");
        for(Map<String,Object> row:choices){
            assert Arrays.asList(SpectraLooks.labels()).contains(row.get("color"));
            assert Arrays.stream(Profile.values()).anyMatch(v->v.title.equals(row.get("profile")));
        }
    }
    public static void main(String[] args){
        check(0xffba42dc,"Orchid","Cel Colour");
        check(0xffbc8b6e,"People","Portrait Soft");
        check(0xff4a8841,"Nature","Landscape");
        check(0xff3888bb,"Seascape","Landscape");
        check(0xff161616,"Standard","Night Glow");
        check(0xfff05b10,"Sunset","Landscape");
        for(int y=0;y<1600;y++)for(int x=0;x<1200;x++)
            p[y*1200+x]=x<600?0xffb427ce:y%24<4?0xff101010:0xfffafafa;
        assert SmartImage.suggest(p,0,0,600,1600,true).get(0).get("profile").equals("Orchid");
        Map<String,Object> text=SmartImage.suggest(p,600,0,1200,1600,true).get(0);
        assert text.get("profile").equals("Document"):text;
        assert text.get("Text protection").equals(1);
        try{SmartImage.suggest(p,0,0,0,0,false);throw new AssertionError();}catch(IllegalArgumentException ok){}
        System.out.println("SmartImage profile, colour, crop, text and empty frame tests passed");
    }
}
