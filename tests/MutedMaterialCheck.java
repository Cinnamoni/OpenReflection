// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Reuse calibrated material routes for sage/cream, dark teal and golden cloth. */
final class MutedMaterialCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int phase,boolean horizontal,int negative) {
        int h=w*4/3;
        if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            if(family==0){
                if(band<4){r=120;g=135;b=110;}
                else if(band<9){r=110;g=116;b=126;}
                else if(band<14){r=164;g=147;b=133;}
                else if(band<18){r=g=b=40;}
                else {r=218;g=222;b=215;}
                if(negative==1&&band<4){r=g=b=130;}
                if(negative==2&&band>=18){r=g=b=140;}
                if(negative==3&&band>=14&&band<18){r=g=b=130;}
            }else if(family==1){
                if(band<8){r=26;g=54;b=54;}
                else if(band<10){r=g=b=38;}
                else if(band<18){r=173;g=128;b=119;}
                else {r=220;g=205;b=194;}
                if(negative==1&&band<8){r=26;g=34;b=74;}
                if(negative==2&&band>=10&&band<18){r=g=b=125;}
                if(negative==3&&band>=18){r=g=b=140;}
            }else{
                if(band<10){r=180;g=170;b=60;}
                else if(band<14){r=120;g=135;b=110;}
                else if(band<16){r=g=b=38;}
                else {r=242;g=230;b=110;}
                if(negative==1&&band<10){r=g=b=170;}
                if(negative==2&&band>=10&&band<14){r=g=b=125;}
                if(negative==3&&band>=16){r=160;g=150;b=40;}
            }
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        int[] expect={SageScene.MUTED_SAGE_MATERIAL,SageScene.TEAL_WARM_MATERIAL,SageScene.GOLD_SAGE_MATERIAL};
        for(int w:new int[]{120,150,300,600,1200})for(int family=0;family<3;family++)
            for(boolean horiz:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3,got=SageScene.classify(fixture(w,family,phase,horiz,0),w,0,0,w,h);
                assert got==expect[family]:"material "+family+" positive got "+got;
                for(int neg=1;neg<=3;neg++){
                    got=SageScene.classify(fixture(w,family,phase,horiz,neg),w,0,0,w,h);
                    assert got!=expect[family]:"material "+family+" negative "+neg+" got "+got;
                }
            }
        System.out.println("Muted material: 480 positive/negative cases");
    }
}
