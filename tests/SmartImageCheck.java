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
            assert "Default".equals(row.get("profile"))||Arrays.stream(Profile.PICKER).anyMatch(v->v.title.equals(row.get("profile")));
        }
    }
    static void scores(){
        int w=64;
        int[] original=new int[w*w],damaged=new int[w*w],rotated=new int[w*w];
        Arrays.fill(original,0xff888888);
        Arrays.fill(damaged,0xff888888);
        for(int i=0;i<w*w;i++){
            if((i%w/4)%2==0)damaged[i]=0xffaaaaaa;
        }
        for(int i=0;i<w*w;i++)rotated[i%w*w+i/w]=damaged[i];
        double a=ProofScore.score(original,damaged,w,0,0,w,w);
        double b=ProofScore.score(original,rotated,w,0,0,w,w);
        assert Math.abs(a-b)<1e-7&&a<100;
        Arrays.fill(original,0xff000000);
        Arrays.fill(damaged,0xff000000);
        for(int i=0;i<w;i++)original[w*i+30]=-1;
        double lost=ProofScore.score(original,damaged,w,0,0,w,w);
        assert lost<95&&ProofScore.score(original,original,w,0,0,w,w)>99.99;
        assert ProofScore.score(original,damaged,w,32,0,w,w)>99.99;
        Arrays.fill(original,0xff808080);
        for(int i=0;i<w*w;i++){
            boolean odd=(i+i/w)%2==0;
            damaged[i]=odd?0xff000000:-1;
            rotated[i]=odd?0xff0000ff:0xffffff00;
        }
        assert ProofScore.score(original,damaged,w,0,0,w,w)>ProofScore.score(original,rotated,w,0,0,w,w);
        System.out.println("Draft scoring: orientation, highlight retention, crop and neutral grain passed");
    }
    static void panelScores(){
        for(int w:new int[]{300,600}){
            int h=w*4/3;
            byte[] raw=new byte[w*h/2];
            for(int i=0;i<raw.length;i++)raw[i]=(byte)((i%5==0)?0x15:0x51);
            byte[] saved=raw.clone();
            int[] inks=Studio.PAPER.clone();
            inks[4]=0xff426591;
            int[] original=Studio.unpack(raw,inks);
            LocalEdits.simulate(original,w,1,3,true);
            int[] source=original.clone();
            int l=13,t=11,r=w-17,b=h-8;
            double[] base=ProofScore.metrics(source,Studio.unpack(raw,Photo.palette),w,l,t,r,b);
            double[] match=ProofScore.autoMetrics(source,raw,inks,w,l,t,r,b,1,3,true);
            assert Math.abs(match[0]-(.60*base[0]+40))<1e-8;
            assert match[1]==base[1]&&match[2]==base[2];
            assert match[0]>ProofScore.autoMetrics(source,raw,inks,w,l,t,r,b,3,3,true)[0];
            assert match[0]>ProofScore.autoMetrics(source,raw,Studio.PAPER,w,l,t,r,b,1,3,true)[0];
            assert match[0]>ProofScore.autoMetrics(source,raw,inks,w,l,t,r,b,1,0,true)[0];
            assert Arrays.equals(saved,raw)&&Arrays.equals(original,source);
            Arrays.fill(source,0,t*w,0xff000000);
            assert match[0]==ProofScore.autoMetrics(source,raw,inks,w,l,t,r,b,1,3,true)[0];
        }
    }
    public static void main(String[] args){
        panelScores();
        scores();
        assert Profile.PICKER.length==12&&new HashSet<>(Arrays.asList(Profile.PICKER)).size()==12;
        assert !Arrays.asList(Profile.PICKER).contains(Profile.STANDARD);
        for(int i=0;i<p.length;i++)p[i]=i%32<3?0xff201027:0xffefa694;
        Map<String,Object> cel=SmartImage.suggest(p,0,0,1200,1600,false).get(0);
        assert Boolean.TRUE.equals(cel.get("illustration"));
        assert (int)cel.get("Adaptive sharpening")>0;
        check(0xffba42dc,"Default","Cel Colour");
        check(0xffbc8b6e,"People","Portrait Soft");
        check(0xff4a8841,"Nature","Landscape");
        check(0xff3888bb,"Seascape","Landscape");
        check(0xff24c4b6,"Seascape","Landscape");
        for(int c:new int[]{0xfff2ddad,0xffbc8b6e,0xff4a8841,0xfff9fafc,0xff808080})
            assert Subjects.tone(Profile.SEA,c)==c;
        assert Quality.luma(Subjects.tone(Profile.SEA,0xff07386b))>Quality.luma(0xff07386b);
        assert Subjects.tone(Profile.SEA,0xff24c4b6)!=0xff24c4b6;
        check(0xff161616,"Default","Night Glow");
        check(0xfff05b10,"Nature","Landscape");
        for(int y=0;y<1600;y++)for(int x=0;x<1200;x++)
            p[y*1200+x]=x<600?0xffb427ce:y%24<4?0xff101010:0xfffafafa;
        assert SmartImage.suggest(p,0,0,600,1600,true).get(0).get("profile").equals("Default");
        Map<String,Object> text=SmartImage.suggest(p,600,0,1200,1600,true).get(0);
        assert text.get("profile").equals("Manga"):text;
        assert text.get("Text protection").equals(1);
        try{SmartImage.suggest(p,0,0,0,0,false);throw new AssertionError();}catch(IllegalArgumentException ok){}
        System.out.println("SmartImage profile, colour, crop, text and empty frame tests passed");
    }
}
