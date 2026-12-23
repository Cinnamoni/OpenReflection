// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Warm-gold material with a small complementary cool costume population. */
final class WarmGoldEnsembleCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            if(band<8){r=221;g=166;b=103;}
            else if(band<12){r=174;g=93;b=72;}
            else if(band<14){r=g=b=38;}
            else if(band<16||band==16&&d==0){r=35;g=55;b=95;}
            else {r=244;g=223;b=164;}
            if(variant==1&&band<8){r=214;g=160;b=112;}
            if(negative==1&&band<8){r=g=b=165;}
            if(negative==2&&band>=12&&band<16){r=g=b=150;}
            if(negative==3&&band>=8&&band<12){r=35;g=55;b=95;}
            if(negative==4&&band>=16){r=150;g=110;b=65;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3,got=SageScene.classify(fixture(w,v,phase,horizontal,0),w,0,0,w,h);
                assert got==SageScene.WARM_GOLD_ENSEMBLE:"warm ensemble "+v+" got "+got;
                for(int neg=1;neg<=4;neg++)assert SageScene.classify(fixture(w,v,phase,horizontal,neg),w,0,0,w,h)!=SageScene.WARM_GOLD_ENSEMBLE:"warm ensemble negative "+v+"/"+neg;
            }
        System.out.println("Warm-gold ensemble: 400 positive/negative palette checks");
    }
}
