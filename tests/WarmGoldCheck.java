// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Gold-rich warm lighting, not sage/olive cloth or entirely dark firelight. */
final class WarmGoldCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            boolean gold=band<(variant==0?8:9),red=band>=(variant==0?8:9)&&band<13;
            boolean dark=band>=13&&band<16;
            if(gold){r=221;g=166;b=103;}
            else if(red){r=174;g=93;b=72;}
            else if(dark){r=36;g=34;b=31;}
            else {r=244;g=223;b=164;}
            if(negative==1&&gold){r=172;g=169;b=166;}
            if(negative==2&&(gold||red)){r=135;g=153;b=183;}
            if(negative==3&&dark){r=145;g=145;b=145;}
            if(negative==4&&band>=16){r=158;g=102;b=69;}
            if(negative==5&&band<4){r=149;g=147;b=119;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horiz:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int got=SageScene.classify(fixture(w,v,phase,horiz,0),w,0,0,w,h);
                assert got==SageScene.WARM_GOLD:"warm gold positive "+v+" got "+got;
                for(int neg=1;neg<=5;neg++)
                    assert SageScene.classify(fixture(w,v,phase,horiz,neg),w,0,0,w,h)!=SageScene.WARM_GOLD:"warm gold negative "+v+"/"+neg;
            }
        System.out.println("Warm gold: 480 palette positive/negative cases across scales and orientations");
    }
}
