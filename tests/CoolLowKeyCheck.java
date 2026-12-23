// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Broad dark architectural palettes, distinct from a neutral spotlight. */
final class CoolLowKeyCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            boolean blue=band<(variant==0?4:12),teal=band>=(variant==0?4:12)&&band<(variant==0?14:18);
            if(blue){r=16;g=29;b=54;}
            else if(teal){r=15;g=26;b=32;}
            else if(variant==0&&band>=18){r=209;g=215;b=218;}
            else {r=g=b=23;}
            if(negative==1&&blue){r=16;g=28;b=32;}
            if(negative==2&&(blue||teal)){r=24;g=24;b=40;}
            if(negative==3&&band<7){r=g=b=160;}
            if(negative==4&&band<2){r=90;g=35;b=23;}
            if(negative==5&&band<2){r=55;g=118;b=42;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horiz:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int got=SageScene.classify(fixture(w,v,phase,horiz,0),w,0,0,w,h);
                assert got==SageScene.COOL_LOW_KEY:"cool low key positive "+v+" got "+got;
                for(int neg=1;neg<=5;neg++)
                    assert SageScene.classify(fixture(w,v,phase,horiz,neg),w,0,0,w,h)!=SageScene.COOL_LOW_KEY:"cool low key negative "+v+"/"+neg;
            }
        System.out.println("Cool low key: 480 palette positive and negative cases at five scales, phase and orientation");
    }
}
