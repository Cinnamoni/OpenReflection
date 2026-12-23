// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Luminous warm/cool character lighting with dark trim and pale highlights. */
final class LuminousGoldCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int v,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            boolean dark=band<2,skin=band>=2&&band<(v==0?7:8);
            boolean gold=band>=(v==0?7:8)&&band<(v==0?10:12);
            boolean blue=band>=(v==0?10:12)&&band<(v==0?15:16);
            boolean white=band>=17;
            if(dark){r=32;g=32;b=37;}
            else if(skin){r=208;g=176;b=156;}
            else if(gold){r=222;g=195;b=148;}
            else if(blue){r=113;g=155;b=211;}
            else if(white){r=224;g=225;b=223;}
            else{r=136;g=136;b=140;}
            if(negative==1&&skin){r=g=b=174;}
            if(negative==2&&dark){r=g=b=132;}
            if(negative==3&&blue){r=g=b=156;}
            if(negative==4&&white){r=g=b=144;}
            if(negative==5&&gold){r=90;g=159;b=50;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horiz:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int got=SageScene.classify(fixture(w,v,phase,horiz,0),w,0,0,w,h);
                assert got==SageScene.LUMINOUS_GOLD:"luminous positive "+v+" got "+got;
                for(int neg=1;neg<=5;neg++)
                    assert SageScene.classify(fixture(w,v,phase,horiz,neg),w,0,0,w,h)!=SageScene.LUMINOUS_GOLD:"luminous negative "+v+"/"+neg;
            }
        System.out.println("Luminous gold: 480 palette positive and negative cases at five scales, phase and orientation");
    }
}
