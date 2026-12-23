// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Gold, warm rose, pale daylight and distinct blue/cyan material populations. */
final class ComplementaryDaylightCheck {
    private static final int[][][] PALETTES={
        {{5,205,150,90},{3,202,127,116},{4,122,164,209},{3,113,185,204},{5,224,220,215}},
        {{4,193,136,87},{4,173,112,99},{3,96,133,175},{2,81,153,164},{3,48,45,43},{4,211,206,200}}
    };
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int k=0;
        for(int[] colour:PALETTES[family])for(int j=0;j<colour[0];j++)bands[k++]=colour;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] c=bands[band];int r=c[1],g=c[2],b=c[3];
            if(negative==1&&r-g>7&&g-b>15)r=g=b=165;
            if(negative==2&&b-r>20&&b-g>12)r=g=b=165;
            if(negative==3&&g-r>12&&b-r>12)r=g=b=165;
            if(negative==4&&r>195&&g>195&&b>195)r=g=b=40;
            int shift=d+variant*2;
            return Ultra.rgb(r+shift,g+shift,b+shift);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<PALETTES.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert got==SageScene.WARM_GOLD_ENSEMBLE:"complementary daylight positive "+f+"/"+v+" got "+got;
                for(int n=1;n<=4;n++) {
                    int neg=SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3);
                    assert neg!=SageScene.WARM_GOLD_ENSEMBLE:"complementary daylight negative "+f+"/"+n+" got "+neg;
                }
            }
        System.out.println("Complementary daylight: 800 positive/negative palette checks at five scales");
    }
}
