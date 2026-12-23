// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Red-led magenta nights must not change true-red, deep-violet or blue scenes. */
final class MagentaNightCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            boolean dark=band<(variant==0?8:7),mid=band>=(variant==0?8:7)&&band<(variant==0?18:17);
            if(dark){r=90;g=30;b=48;}
            else if(mid){r=162;g=73;b=116;}
            else if(variant==1&&band==19){r=246;g=211;b=230;}
            else {r=g=b=38;}
            if(negative==1&&(dark||mid)){b=g;}
            if(negative==2&&(dark||mid)){r=38;g=57;b=132;}
            if(negative==3&&dark){r=75;g=25;b=77;}
            if(negative==4&&dark){r=233;g=216;b=228;}
            if(negative==5&&band<8){r=160;g=153;b=39;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horiz:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3,expected=v==0?SageScene.MAGENTA_NIGHT:SageScene.MAGENTA_GLOW;
                int got=SageScene.classify(fixture(w,v,phase,horiz,0),w,0,0,w,h);
                assert got==expected:"magenta positive "+v+" got "+got;
                for(int neg=1;neg<=5;neg++){
                    got=SageScene.classify(fixture(w,v,phase,horiz,neg),w,0,0,w,h);
                    assert got!=SageScene.MAGENTA_NIGHT&&got!=SageScene.MAGENTA_GLOW:"magenta negative "+v+"/"+neg;
                }
            }
        System.out.println("Magenta night: 480 palette positive/negative cases across scales and orientations");
    }
}
