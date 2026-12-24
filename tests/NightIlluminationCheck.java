// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
/** Separate dim violet relief, violet illumination, muted cyan and mixed light. */
final class NightIlluminationCheck {
    private static final int[][][] PALETTES={
        {{4,45,28,58},{10,32,35,65},{4,60,51,91},{2,35,33,35}},
        {{12,122,85,160},{2,169,132,203},{4,48,30,75},{2,230,225,232}},
        {{12,122,85,160},{4,169,132,203},{4,48,30,75}},
        {{7,35,50,56},{7,97,118,128},{5,114,115,115},{1,194,194,199}},
        {{6,80,120,137},{4,30,44,64},{5,177,135,120},{3,90,119,155},{2,195,194,196}},
        {{6,137,112,125},{4,147,111,113},{3,213,208,210},{4,59,42,66},{3,140,137,140}}
    };
    private static final int[] EXPECTED={SageScene.DARK_VIOLET_RELIEF,SageScene.VIOLET_PAPER,SageScene.LOW_VIOLET_PAPER,SageScene.CYAN_NEUTRAL_LIGHT,SageScene.COOL_SPECTRAL,SageScene.LOW_KEY_VIOLET};
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int k=0;for(int[] c:PALETTES[family])for(int j=0;j<c[0];j++)bands[k++]=c;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] c=bands[band];int r=c[1],g=c[2],b=c[3];
            if(negative==1){r=g=b=(r+g+b)/3;}
            if(negative==2&&family<3&&b-g>10){r=40;g=125;b=58;}
            if(negative==2&&family==3&&g-r>5){r=g=b=(r+g+b)/3;}
            if(negative==2&&family==4&&r-g>20){r=g=b=145;}
            if(negative==2&&family==5&&r-g>10){r=g=b=135;}
            if(negative==3&&family<3&&r<100){r=215;g=217;b=219;}
            if(negative==3&&family==3&&r<80){r=218;g=218;b=222;}
            if(negative==3&&family==4&&b-r>20){r=g=b=135;}
            if(negative==3&&family==5&&b-g>8){r=52;g=139;b=145;}
            int shift=d+variant*2;return Ultra.rgb(r+shift,g+shift,b+shift);
        });
    }
    private static boolean newNight(int c){return c>=SageScene.DARK_VIOLET_RELIEF&&c<=SageScene.CYAN_NEUTRAL_LIGHT;}
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<PALETTES.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert got==EXPECTED[f]:"night illumination positive "+f+"/"+v+" got "+got;
                for(int n=1;n<=3;n++){
                    int neg=SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3);
                    assert !newNight(neg)&&neg!=EXPECTED[f]:"night illumination negative "+f+"/"+n+" got "+neg;
                }
            }
        int t=Ultra.rgb(111,112,113);
        assert SkipperHybrid.cyanMidtoneLight(Ultra.rgb(255,255,255),t,100)==t;
        assert SkipperHybrid.cyanMidtoneLight(Ultra.rgb(10,10,10),t,100)==t;
        assert SkipperHybrid.cyanMidtoneLight(Ultra.rgb(105,135,140),t,0)==t;
        assert Quality.luma(SkipperHybrid.cyanMidtoneLight(Ultra.rgb(130,131,132),t,100))>Quality.luma(t);
        int[] test={Ultra.rgb(40,40,40),Ultra.rgb(40,40,40),Ultra.rgb(40,40,40),Ultra.rgb(40,40,40),Ultra.rgb(40,40,40),Ultra.rgb(40,40,40),Ultra.rgb(40,40,40),Ultra.rgb(40,40,40),Ultra.rgb(40,40,40)};
        assert SkipperHybrid.violetShadowRelief(test,4,3,3,t,0)==t;
        assert Quality.luma(SkipperHybrid.violetShadowRelief(test,4,3,3,t,100))<Quality.luma(t);
        for(int r=0;r<64;r+=5)for(int g=0;g<64;g+=5)for(int b=0;b<64;b+=5){
            float[] f=VioletPaperInk.recipe((r<<12)|(g<<6)|b);
            float sum=0;for(float z:f){assert Float.isFinite(z)&&z>=0&&z<=1.00001f;sum+=z;}
            assert Math.abs(sum-1)<.00001f&&f[2]==0&&f[5]==0:"invalid violet pigment fraction";
        }
        System.out.println("Night illumination: 1920 palette cases plus local target guards");
    }
}
