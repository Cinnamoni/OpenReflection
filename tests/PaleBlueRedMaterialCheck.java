// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Cool blue/cyan highlights and warm rose/crimson accents across light fabrics. */
final class PaleBlueRedMaterialCheck {
    private static final int[][][] PALETTES={
        {{4,125,153,207},{3,78,105,162},{4,212,97,106},{1,46,42,54},{8,231,230,235}},
        {{4,91,147,196},{3,75,113,166},{4,194,80,74},{2,43,41,48},{7,213,222,229}}
    };
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int k=0;
        for(int[] colour:PALETTES[family])for(int j=0;j<colour[0];j++)bands[k++]=colour;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] c=bands[band];int r=c[1],g=c[2],b=c[3];
            if(negative==1&&r-g>25)r=g=b=160;
            if(negative==2&&b-r>25&&b-g>12)r=g=b=175;
            if(negative==3&&r>190&&g>190&&b>190)r=g=b=70;
            if(negative==4&&r-g>25){r=227;g=177;b=85;}
            int shift=d+variant*2;
            return Ultra.rgb(r+shift,g+shift,b+shift);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<PALETTES.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert got==SageScene.COOL_LOW_KEY:"pale blue red positive "+f+"/"+v+" got "+got;
                for(int n=1;n<=4;n++){
                    int neg=SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3);
                    assert neg!=SageScene.COOL_LOW_KEY:"pale blue red negative "+f+"/"+n+" got "+neg;
                }
            }
        System.out.println("Pale blue red material: 800 palette checks at five scales, orientations and phases");
    }
}
