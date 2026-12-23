// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Intense red/orange-gold shadowed scenes and bounded local target changes. */
final class VividWarmCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            if(band<7){r=230;g=40;b=17;}
            else if(band<13){r=245;g=138;b=15;}
            else if(band<17){r=65;g=17;b=9;}
            else if(band<19){r=g=b=variant==0?35:70;}
            else {r=236;g=228;b=220;}
            if(variant==1&&band<7){r=220;g=64;b=23;}
            if(negative==1&&band<13){r=145;g=90;b=65;}
            if(negative==2&&band<19){r=235;g=125;b=35;}
            if(negative==3&&band>=17){r=162;g=65;b=18;}
            if(negative==4&&band>=7&&band<13){r=176;g=38;b=35;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    private static boolean vivid(int id){return id==SageScene.VIVID_WARM||id==SageScene.VIVID_WARM_CHARCOAL;}
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3,got=SageScene.classify(fixture(w,v,phase,horizontal,0),w,0,0,w,h);
                assert vivid(got):"warm positive "+v+" got "+got;
                for(int neg=1;neg<=4;neg++){
                    got=SageScene.classify(fixture(w,v,phase,horizontal,neg),w,0,0,w,h);
                    assert !vivid(got):"warm negative "+v+"/"+neg+" got "+got;
                }
            }
        int target=Ultra.rgb(130,90,75);
        for(int y=0;y<256;y++)assert SkipperHybrid.vividWarmTarget(Ultra.rgb(y,y,y),target,100)==target:"neutral target changed";
        assert SkipperHybrid.vividWarmTarget(Ultra.rgb(240,60,10),target,0)==target:"zero strength";
        assert SkipperHybrid.vividWarmTarget(Ultra.rgb(240,60,10),target,100)!=target:"saturated red target unchanged";
        assert SkipperHybrid.vividWarmTarget(Ultra.rgb(240,158,10),target,100)!=target:"gold target unchanged";
        assert SkipperHybrid.vividWarmTarget(Ultra.rgb(30,150,225),target,100)==target:"blue changed";
        System.out.println("Vivid warm: 400 palette checks and neutral/strength target guards");
    }
}
