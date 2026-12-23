// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Blue tonal fields with pale surfaces: reuse the sky diffuser without a filename/subject test. */
final class CoolBlueTonalRangeCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            if(band<7){r=variant==0?55:48;g=variant==0?78:60;b=114;}
            else if(band<15){r=variant==0?104:118;g=variant==0?130:144;b=variant==0?166:181;}
            else if(band<18){r=156;g=173;b=196;}
            else {r=g=b=216;}
            // Saturated cyan without pale tonal surfaces, dark navy only,
            // green foliage, and red-dominant complementary lighting.
            if(negative==1&&band>=15){r=40;g=150;b=190;}
            if(negative==2&&band>=7&&band<15){r=20;g=35;b=75;}
            if(negative==3&&band>=18){r=90;g=149;b=75;}
            if(negative==4&&band>=18){r=200;g=75;b=70;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3,got=SageScene.classify(fixture(w,v,phase,horizontal,0),w,0,0,w,h);
                assert got==SageScene.SKY_CREW:"cool blue positive "+v+" got "+got;
                for(int neg=1;neg<=4;neg++){
                    got=SageScene.classify(fixture(w,v,phase,horizontal,neg),w,0,0,w,h);
                    assert got!=SageScene.SKY_CREW:"cool blue negative "+v+"/"+neg+" got "+got;
                }
            }
        System.out.println("Cool blue tonal range: 400 positive/negative palette checks");
    }
}
