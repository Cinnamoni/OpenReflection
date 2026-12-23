// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Distinct neutral, cool-blue, warm-rose and low-key crimson palettes. */
final class VioletMaterialCrimsonCheck {
    private static final int[][][] PALETTES={
        {{5,28,27,30},{5,229,230,236},{4,106,110,128},{4,151,153,160},{2,218,199,190}},
        {{5,228,230,237},{2,210,213,221},{7,100,113,161},{3,163,174,209},{2,109,117,128},{1,54,55,62}},
        {{5,239,221,220},{4,225,203,194},{5,211,145,141},{3,151,120,171},{2,123,131,159},{1,62,56,62}},
        {{10,28,21,25},{5,105,37,42},{3,58,25,29},{1,149,43,45},{1,166,145,143}}
    };
    private static final int[] EXPECTED={SageScene.MUTED_NEUTRAL,SageScene.MUTED_NEUTRAL,SageScene.PASTEL_ROSE,SageScene.MAGENTA_NIGHT};
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int k=0;
        for(int[] colour:PALETTES[family])for(int j=0;j<colour[0];j++)bands[k++]=colour;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] c=bands[band];int r=c[1],g=c[2],b=c[3];
            if(negative==1){r=g=b=(r+g+b)/3;}
            if(negative==2&&family<3&&r>200&&g>175){r=42;g=44;b=48;}
            if(negative==2&&family==3&&r<65){r=238;g=235;b=232;}
            if(negative==3&&family<3&&b-r>8){r=40;g=180;b=90;}
            if(negative==3&&family==3&&r-g>25){r=40;g=105;b=180;}
            int shift=d+variant*2;return Ultra.rgb(r+shift,g+shift,b+shift);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<PALETTES.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert got==EXPECTED[f]:"violet/crimson positive "+f+"/"+v+" got "+got;
                for(int n=1;n<=3;n++){
                    int neg=SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3);
                    assert neg!=EXPECTED[f]:"violet/crimson negative "+f+"/"+n+" got "+neg;
                }
            }
        System.out.println("Violet material and crimson: 1280 palette checks, five scales and two orientations");
    }
}
