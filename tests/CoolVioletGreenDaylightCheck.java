// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Pale cool surfaces and violet midtones beside green daylight. */
final class CoolVioletGreenDaylightCheck {
    private static final int[][][] PALETTES={
        {{7,230,232,236},{3,107,121,169},{2,111,96,159},{5,121,159,106},{2,198,191,187},{1,48,48,49}},
        {{6,221,222,235},{3,91,106,158},{2,131,112,166},{4,101,142,89},{3,160,170,171},{1,236,216,206},{1,49,44,45}}
    };
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int k=0;
        for(int[] colour:PALETTES[family])for(int j=0;j<colour[0];j++)bands[k++]=colour;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] c=bands[band];int r=c[1],g=c[2],b=c[3];
            if(negative==1&&b-r>15&&b-g>15)r=g=b=145;
            if(negative==2&&g-r>10&&g-b>10)r=g=b=158;
            if(negative==3&&r>200&&g>200&&b>200)r=g=b=48;
            if(negative==4&&r-g>10&&b-g>15)r=g=b=145;
            int shift=d+variant*2;
            return Ultra.rgb(r+shift,g+shift,b+shift);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<PALETTES.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert got==SageScene.COOL_VIOLET_GREEN:"cool violet green daylight positive "+f+"/"+v+" got "+got;
                for(int n=1;n<=4;n++){
                    int neg=SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3);
                    assert neg!=SageScene.COOL_VIOLET_GREEN:"cool violet green daylight negative "+f+"/"+n+" got "+neg;
                }
            }
        int t=Ultra.rgb(205,191,193);
        assert SkipperHybrid.retainVioletDaylightBlush(Ultra.rgb(215,215,215),t,100)==t;
        assert SkipperHybrid.retainVioletDaylightBlush(Ultra.rgb(150,160,215),t,100)==t;
        assert SkipperHybrid.retainVioletDaylightBlush(Ultra.rgb(247,204,205),t,0)==t;
        assert SkipperHybrid.retainVioletDaylightBlush(Ultra.rgb(255,90,80),t,100)==t;
        int rose=SkipperHybrid.retainVioletDaylightBlush(Ultra.rgb(247,204,205),t,100);
        assert (rose>>16&255)>(t>>16&255)&&(rose>>8&255)<(t>>8&255):"blush separation";
        System.out.println("Cool violet green daylight: 800 palette checks at five scales, orientations and phases");
    }
}
