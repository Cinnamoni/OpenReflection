// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Pale daylight with cool-blue and gold material, and smooth local target retention. */
final class HighKeyMixedCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            if(band<9){r=235;g=231;b=219;}
            else if(band<13){r=variant==0?158:171;g=variant==0?173:186;b=variant==0?191:203;}
            else if(band<16){r=222;g=163;b=106;}
            else if(band<19){r=173;g=159;b=157;}
            else {r=g=b=75;}
            if(negative==1&&band<9){r=g=b=100;}
            if(negative==2&&band>=9&&band<13){r=g=b=193;}
            if(negative==3&&band>=13&&band<16){r=208;g=147;b=143;}
            if(negative==4&&band>=16&&band<19){r=80;g=145;b=72;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3,got=SageScene.classify(fixture(w,v,phase,horizontal,0),w,0,0,w,h);
                assert got==SageScene.HIGH_KEY_MIXED:"high key positive "+v+" got "+got;
                for(int neg=1;neg<=4;neg++){
                    got=SageScene.classify(fixture(w,v,phase,horizontal,neg),w,0,0,w,h);
                    assert got!=SageScene.HIGH_KEY_MIXED:"high key negative "+v+"/"+neg+" got "+got;
                }
            }
        int original=Ultra.rgb(170,160,150),target=Ultra.rgb(210,200,190);
        int pale=SkipperHybrid.retainHighKeyTarget(Ultra.rgb(220,215,210),original,target);
        assert (pale>>16&255)>170&&(pale>>16&255)<210:"pale blend out of range";
        assert SkipperHybrid.retainHighKeyTarget(Ultra.rgb(30,40,100),original,target)==target:"dark blue changed";
        assert SkipperHybrid.retainHighKeyTarget(Ultra.rgb(245,100,20),original,target)==target:"vivid orange changed";
        System.out.println("High-key mixed: 400 synthetic palette checks and target retention guards");
    }
}
