// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Separate high-key warm, subdued rose, pale blue with warm material, and dark red rim light. */
final class PastelWarmMaterialCheck {
    private static final int[][][] PALETTES={
        {{9,238,225,221},{6,233,180,166},{4,227,202,190},{1,105,100,103}},
        {{5,152,117,123},{5,203,134,130},{5,134,108,151},{2,47,42,51},{3,193,178,187}},
        {{7,130,182,195},{3,150,130,190},{5,224,223,229},{5,225,194,185}},
        {{4,112,24,35},{4,50,37,61},{8,26,29,37},{4,128,109,124}},
        {{7,110,26,29},{10,35,31,30},{3,126,48,42}}
    };
    private static final int[] EXPECTED={SageScene.SPECTRAL_GOLD,SageScene.PASTEL_ROSE,SageScene.SPECTRAL_GOLD,SageScene.LAVENDER_BLOOM,SageScene.LAVENDER_BLOOM};
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int k=0;for(int[] c:PALETTES[family])for(int j=0;j<c[0];j++)bands[k++]=c;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] c=bands[band];int r=c[1],g=c[2],b=c[3];
            if(negative==1){r=g=b=(r+g+b)/3;}
            if(negative==2&&family==0&&r-g>25){r=g=b=210;}
            if(negative==2&&family==1&&b-g>10){r=g=b=145;}
            if(negative==2&&family==2&&b-r>20){r=g=b=165;}
            if(negative==3&&family==0){r/=2;g/=2;b/=2;}
            if(negative==3&&family==1&&r>150){r=50;g=75;b=115;}
            if(negative==3&&family==2&&r-g>20){r=g=b=175;}
            if(negative==2&&family>=3&&r-g>35){r=g=b=40;}
            if(negative==3&&family>=3){r+=100;g+=100;b+=100;}
            if(negative==4&&family==2&&r-g>20){r=215;g=198;b=190;}
            if(negative==4&&family>=3&&band<6){r=32;g=112;b=55;}
            int shift=d+variant*2;return Ultra.rgb(r+shift,g+shift,b+shift);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<PALETTES.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert got==EXPECTED[f]:"pastel material positive "+f+"/"+v+" got "+got;
                for(int n=1;n<=(f>=2?4:3);n++){
                    int neg=SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3);
                    assert neg!=EXPECTED[f]:"pastel material negative "+f+"/"+n+" got "+neg;
                }
            }
        System.out.println("Pastel warm material: 1840 palette cases");
    }
}
