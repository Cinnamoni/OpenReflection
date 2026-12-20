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
    static PanelFidelity compareCells(int[] source,int[] display,int w){
        PanelFidelity panel=new PanelFidelity(w,source.length/w);
        for(int i=0;i<source.length;i++){
            double error=Math.sqrt(Perceptual.distance(Colour.lab(source[i]),Colour.lab(display[i])));
            panel.saturation(Colour.lab(source[i]),Colour.lab(display[i]),16);
            panel.cell(i%w,i/w,source[i],display[i],16,error);
        }
        return panel;
    }
    static void tonalChecks(){
        int[] src=new int[1024],flat=src.clone(),strong=src.clone();
        Arrays.fill(src,0xffbc7888);
        Arrays.fill(flat,0xff888888);
        Arrays.fill(strong,0xffff1050);
        PanelFidelity exact=compareCells(src,src,32);
        assert exact.saturationScore()==1;
        assert compareCells(src,flat,32).saturationScore()<.65;
        assert compareCells(src,strong,32).saturationScore()<.65;
        for(PanelFidelity.Scene scene:PanelFidelity.Scene.values())
            assert exact.points(1,scene)==76;
        assert exact.shadowScore(.42)==.42&&exact.highlightScore(.42)==.42;
        for(int start:new int[]{12,100,195}){
            for(int i=0;i<src.length;i++){
                int value=start+i%8*6;
                src[i]=Ultra.rgb(value,value,value);
                flat[i]=start==12?0xff000000:start==195?-1:0xff777777;
                strong[i]=Ultra.rgb(255-value,255-value,255-value);
            }
            PanelFidelity ok=compareCells(src,src,32),clipped=compareCells(src,flat,32);
            assert ok.contrastScore(.5)==1&&clipped.contrastScore(.5)<.5;
            assert compareCells(src,strong,32).contrastScore(.5)<.25;
            if(start==12){
                assert ok.shadowScore(.5)==1&&clipped.shadowScore(.5)==0;
                assert clipped.highlightScore(.5)==.5;
                assert clipped.points(.8,PanelFidelity.Scene.NIGHT)<clipped.points(.8,PanelFidelity.Scene.GENERAL);
            }
            if(start==195){
                assert ok.highlightScore(.5)==1&&clipped.highlightScore(.5)==0;
                assert clipped.shadowScore(.5)==.5;
            }
        }
    }
    static void fidelityChecks(){
        int[] src=new int[64*64],stepped=src.clone(),bars=src.clone();
        for(int i=0;i<src.length;i++){
            int x=i%64;
            src[i]=Ultra.rgb(40,80+2*x,235);
            stepped[i]=Ultra.rgb(40,80+16*(x/8),235);
            bars[i]=Ultra.rgb(40,80+2*x+(x%2==0?8:-8),235);
        }
        assert compareCells(src,src,64).gradientScore(0)==1;
        assert compareCells(src,stepped,64).gradientScore(0)<.85;
        assert compareCells(src,bars,64).gradientScore(0)<.85;
        assert compareCells(src,stepped,1).gradientScore(0)<.85;
        for(int colour:new int[]{0xffdb9872,0xff5178ef,0xff40bc57,0xffe03444,0xff9933bd}){
            Arrays.fill(src,0xffaaaaaa);
            Arrays.fill(src,0,128,colour);
            Arrays.fill(stepped,0xffaaaaaa);
            assert compareCells(src,src,64).regional()==1;
            assert compareCells(src,stepped,64).regional()<.90;
            src[0]=colour;Arrays.fill(src,1,128,0xffaaaaaa);
            assert compareCells(src,stepped,64).regional()>.98;
        }
        PanelFidelity crisp=new PanelFidelity(1,1),blur=new PanelFidelity(1,1),inverted=new PanelFidelity(1,1);
        for(int i=0;i<100;i++){
            crisp.edge(96,96);blur.edge(96,18);inverted.edge(96,-96);
        }
        assert crisp.detailScore(0)>blur.detailScore(0)&&blur.detailScore(0)>inverted.detailScore(0);
        // End to end: a single-pixel dark line on simulated paper.
        int w=300;
        int[] source=new int[w*400];
        Arrays.fill(source,Studio.PAPER[1]);
        byte[] line=new byte[source.length/2];
        Arrays.fill(line,(byte)0x11);
        byte[] blank=line.clone();
        for(int y=0;y<400;y++){
            source[y*w+120]=Studio.PAPER[0];
            line[(y*w+120)/2]=0x01;
        }
        assert ProofScore.autoMetrics(source,line,Studio.PAPER,w,0,0,w,400,0,0,false)[0]>
            ProofScore.autoMetrics(source,blank,Studio.PAPER,w,0,0,w,400,0,0,false)[0]+4;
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
            assert Math.abs(match[0]-(.24*base[0]+76))<1e-8;
            // A perfect ramp can improve the Smoothest ranking by up to 25%.
            assert match[1]>=base[1]-1e-10&&match[1]<=.75*base[1]+.25+1e-10;
            assert match[2]==base[2];
            assert match[0]>ProofScore.autoMetrics(source,raw,inks,w,l,t,r,b,3,3,true)[0];
            assert match[0]>ProofScore.autoMetrics(source,raw,Studio.PAPER,w,l,t,r,b,1,3,true)[0];
            assert match[0]>ProofScore.autoMetrics(source,raw,inks,w,l,t,r,b,1,0,true)[0];
            assert Arrays.equals(saved,raw)&&Arrays.equals(original,source);
            Arrays.fill(source,0,t*w,0xff000000);
            assert match[0]==ProofScore.autoMetrics(source,raw,inks,w,l,t,r,b,1,3,true)[0];
        }
    }
    public static void main(String[] args){
        tonalChecks();
        PanelFidelity risk=new PanelFidelity(2,1);
        risk.cell(0,0,0xff777777,0xff333333,16,.1);
        risk.cell(1,0,0xff999999,0xffeeeeee,16,.1);
        double halo=risk.penalty();
        assert halo>0;
        risk.saturation(Colour.lab(0xff999999),Colour.lab(0xffff0000),16);
        double vivid=risk.penalty();
        assert vivid>halo;
        risk.flatNoise(16,3600);
        assert risk.penalty()>vivid;
        fidelityChecks();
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
