// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Mixed blue illumination and gold surfaces, without image-specific coordinates. */
final class SpectralGoldCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int v,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            boolean gold=band<(v==0?5:2), violet=band>=(v==0?5:2)&&band<(v==0?9:6);
            boolean cyan=band>=(v==0?9:6)&&band<(v==0?12:11);
            boolean blue=band>=(v==0?12:11)&&band<(v==0?16:17);
            if(gold){r=224;g=194;b=145;}
            else if(violet){r=109;g=83;b=163;}
            else if(cyan){r=110;g=186;b=239;}
            else if(blue){r=65;g=73;b=179;}
            else if(band<18){r=29;g=30;b=31;}
            else{r=221;g=220;b=218;}
            if(negative==1&&gold){r=g=b=185;}
            if(negative==2&&violet){r=g=b=131;}
            if(negative==3&&(cyan||blue)){r=g=b=130;}
            if(negative==4&&(cyan||blue)){r=86;g=88;b=174;}
            if(negative==5&&gold){r=108;g=150;b=62;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horiz:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int got=SageScene.classify(fixture(w,v,phase,horiz,0),w,0,0,w,h);
                assert got==SageScene.SPECTRAL_GOLD:"spectral positive "+v+" got "+got;
                for(int neg=1;neg<=5;neg++)
                    assert SageScene.classify(fixture(w,v,phase,horiz,neg),w,0,0,w,h)!=SageScene.SPECTRAL_GOLD:"spectral negative "+v+"/"+neg;
            }
        System.out.println("Spectral gold: 480 palette positive and negative cases at five scales, phase and orientation");
    }
}
