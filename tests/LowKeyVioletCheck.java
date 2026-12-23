// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Rose/violet low-key atmospheres, warm reflections and neutral shadows. */
final class LowKeyVioletCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int v,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            boolean dark=band<(v==0?8:7);
            boolean violet=band>=(v==0?8:7)&&band<(v==0?14:15);
            boolean warm=band>=(v==0?14:15)&&band<18;
            if(dark){r=29;g=29;b=33;}
            else if(violet){r=v==0?112:138;g=v==0?84:103;b=v==0?142:157;}
            else if(warm){r=135;g=103;b=96;}
            else {r=179;g=153;b=203;}
            if(negative==1&&dark){r=g=b=150;}
            if(negative==2&&violet){r=g=b=116;}
            if(negative==3&&warm){r=g=b=121;}
            if(negative==4&&band>=16){r=g=b=220;}
            if(negative==5&&warm){r=54;g=127;b=62;}
            if(negative==6&&band<12){r=29;g=29;b=33;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horiz:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int got=SageScene.classify(fixture(w,v,phase,horiz,0),w,0,0,w,h);
                assert got==SageScene.LOW_KEY_VIOLET:"violet haze positive "+v+" got "+got;
                for(int neg=1;neg<=6;neg++)
                    assert SageScene.classify(fixture(w,v,phase,horiz,neg),w,0,0,w,h)!=SageScene.LOW_KEY_VIOLET:"violet haze negative "+v+"/"+neg;
            }
        System.out.println("Low-key violet: 560 palette positive/negative cases at five scales, phases and orientation");
    }
}
