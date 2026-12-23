// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Complementary gold and rose illumination, blue/cyan sky and olive foliage. */
final class WarmOliveSkyCheck {
    private static final int[][][] PALETTES={
        {{5,235,172,74},{3,220,145,130},{3,95,149,200},{1,83,95,42},{2,71,124,42},{1,60,55,51},{5,220,221,215}},
        {{12,40,39,30},{2,64,79,48},{2,205,143,78},{2,140,76,42},{1,79,116,176},{1,215,150,127}}
    };
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int k=0;
        for(int[] colour:PALETTES[family])for(int j=0;j<colour[0];j++)bands[k++]=colour;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] c=bands[band];int r=c[1],g=c[2],b=c[3];
            if(negative==1&&r-g>25)r=g+4;
            if(negative==2&&b-r>20&&b-g>12)r=g=b=130;
            if(negative==3&&g-r>4&&g-b>8)r=g=b=90;
            if(negative==4&&r-g>4&&g-b>30)r=g=b=155;
            int shift=d+variant*2;
            return Ultra.rgb(r+shift,g+shift,b+shift);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<PALETTES.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert got==SageScene.PASTEL_ROSE:"warm olive sky positive "+f+"/"+v+" got "+got;
                for(int n=1;n<=4;n++){
                    int neg=SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3);
                    assert neg!=SageScene.PASTEL_ROSE:"warm olive sky negative "+f+"/"+n+" got "+neg;
                }
            }
        System.out.println("Warm olive sky: 800 palette checks at five scales, orientations and phases");
    }
}
