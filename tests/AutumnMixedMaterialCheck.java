// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Saturated warm foliage, complementary greens and neutral material.
 * The palette covers independent tonal ranges rather than a subject or position. */
final class AutumnMixedMaterialCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            if(band<5){r=211;g=72;b=39;}
            else if(band<8){r=221;g=151;b=64;}
            else if(band<10){r=91;g=132;b=72;}
            else if(band<14){r=g=b=48;}
            else if(band<17){r=128;g=126;b=122;}
            else {r=220;g=220;b=215;}
            if(variant==1){if(band<5){r=184;g=64;b=36;}else if(band<8){r=213;g=143;b=83;}}
            if(negative==1&&band<5){r=g=b=130;}
            if(negative==2&&band>=5&&band<8){r=g=b=170;}
            if(negative==3&&band>=8&&band<10){r=g=b=120;}
            if(negative==4&&band>=10&&band<14){r=g=b=130;}
            if(negative==5&&band>=14){r=53;g=136;b=213;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,v,phase,h,0),w,0,0,w,w*4/3);
                assert got==SageScene.WARM_GOLD_ENSEMBLE:"autumn material positive "+v+" got "+got;
                for(int n=1;n<=5;n++)
                    assert SageScene.classify(fixture(w,v,phase,h,n),w,0,0,w,w*4/3)!=SageScene.WARM_GOLD_ENSEMBLE:"autumn material negative "+v+"/"+n;
            }
        System.out.println("Autumn mixed material: 480 palette checks across five scales, orientations and phases");
    }
}
