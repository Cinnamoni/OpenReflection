// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Palette families and exposure limits for warm cloth, sage and blue accent light. */
final class MaterialLightCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            if(family==0){
                if(band<4){r=120;g=135;b=110;}
                else if(band<10){r=125;g=122;b=118;}
                else if(band<14){r=g=b=40;}
                else if(band<19){r=210;g=215;b=210;}
                else {r=164;g=147;b=133;}
                if(negative==1&&band<4){r=g=b=130;}
                if(negative==2&&band>=14&&band<19){r=g=b=140;}
            }else if(family==1){
                if(band<4){r=120;g=135;b=110;}
                else if(band<16){r=222;g=210;b=198;}
                else if(band==16){r=g=b=40;}
                else {r=g=b=130;}
                if(negative==1&&band<4){r=g=b=130;}
                if(negative==2&&band>=4&&band<16){r=170;g=150;b=135;}
            }else if(family==2){
                if(band<7){r=180;g=138;b=132;}
                else if(band<14){r=165;g=148;b=140;}
                else if(band<16){r=216;g=218;b=211;}
                else if(band<18){r=g=b=40;}
                else {r=g=b=130;}
                if(negative==1&&band<14){r=g=b=150;}
                if(negative==2&&band>=14&&band<16){r=g=b=150;}
            }else{
                if(band<14){r=18;g=24;b=40;}
                else if(band<16){r=70;g=105;b=155;}
                else if(band<18){r=172;g=123;b=140;}
                else if(band==18){r=139;g=105;b=140;}
                else {r=114;g=81;b=87;}
                if(negative==1&&band<14){r=g=b=25;}
                if(negative==2&&band>=16){r=60;g=100;b=145;}
            }
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        int[] exp={SageScene.BRIGHT_SAGE_MATERIAL,SageScene.BRIGHT_SAGE_MATERIAL,
            SageScene.WARM_NEUTRAL_MATERIAL,SageScene.DARK_BLUE_ACCENT};
        for(int w:new int[]{120,150,300,600,1200})for(int family=0;family<4;family++)
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3,got=SageScene.classify(fixture(w,family,phase,horizontal,0),w,0,0,w,h);
                assert got==exp[family]:"light material "+family+" positive got "+got;
                for(int neg=1;neg<=2;neg++){
                    got=SageScene.classify(fixture(w,family,phase,horizontal,neg),w,0,0,w,h);
                    assert got!=exp[family]:"light material "+family+" negative "+neg+" got "+got;
                }
            }
        System.out.println("Material lighting: 480 positive/negative palette checks");
    }
}
