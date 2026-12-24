// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Luminous cyan, pale cool material, and green/red/dark controls. */
final class BrightCyanMaterialCheck {
    private static final int[][][] PALETTES={
        {{6,100,170,200},{5,155,190,214},{5,196,216,233},{2,222,225,229},{2,216,204,219}},
        {{7,75,155,199},{6,125,187,211},{5,172,220,245},{2,210,190,125}}
    };
    private static final int[] EXPECTED={SageScene.PASTEL_ROSE,SageScene.TEAL_STARFIELD};
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int k=0;for(int[] c:PALETTES[family])for(int j=0;j<c[0];j++)bands[k++]=c;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] c=bands[band];int r=c[1],g=c[2],b=c[3];
            if(negative==1){r=g=b=(r+g+b)/3;}
            if(negative==2&&band<6){r=45;g=150;b=62;}
            if(negative==3){r/=3;g/=3;b/=3;}
            if(negative==4&&band<5){r=200;g=55;b=70;}
            int shift=d+variant*2;return Ultra.rgb(r+shift,g+shift,b+shift);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<PALETTES.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert got==EXPECTED[f]:"cyan material positive "+f+"/"+v+" got "+got;
                for(int n=1;n<=4;n++){
                    int neg=SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3);
                    assert neg!=EXPECTED[f]:"cyan material negative "+f+"/"+n+" got "+neg;
                }
            }
        System.out.println("Bright cyan material: 800 palette cases");
    }
}
