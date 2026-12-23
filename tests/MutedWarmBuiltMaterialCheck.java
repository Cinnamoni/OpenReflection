// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Warm masonry and painted wood balanced against muted gray cast shadows. */
final class MutedWarmBuiltMaterialCheck {
    private static final int[][][] PALETTES={
        {{5,225,201,151},{4,164,117,91},{6,48,44,42},{4,129,126,124},{1,120,118,102}},
        {{4,213,174,120},{3,221,214,204},{4,158,135,111},{2,50,46,44},{6,130,127,125},{1,120,118,102}}
    };
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int k=0;
        for(int[] colour:PALETTES[family])for(int j=0;j<colour[0];j++)bands[k++]=colour;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] c=bands[band];int r=c[1],g=c[2],b=c[3];
            if(negative==1&&r-g>25)r=g=b=160;
            if(negative==2&&g-b>15)r=g=b=170;
            if(negative==3&&r<65)r=g=b=130;
            if(negative==4&&r>200){r=85;g=145;b=206;}
            int shift=d+variant*2;
            return Ultra.rgb(r+shift,g+shift,b+shift);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<PALETTES.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert got==SageScene.WARM_GOLD_ENSEMBLE:"muted warm material positive "+f+"/"+v+" got "+got;
                for(int n=1;n<=4;n++){
                    int neg=SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3);
                    assert neg!=SageScene.WARM_GOLD_ENSEMBLE:"muted warm material negative "+f+"/"+n+" got "+neg;
                }
            }
        System.out.println("Muted warm built material: 800 palette checks at five scales, orientations and phases");
    }
}
