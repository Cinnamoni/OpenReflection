// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Complementary muted warm/cool, textile and gold-material palette routes.
 * Synthetic bands are deliberately independent of any artwork or position. */
final class SharedPortraitPaletteCheck {
    private static final int[][][] PALETTES={
        {{5,151,131,119},{4,139,112,130},{5,121,103,98},{3,164,151,130},{2,105,87,113},{1,180,145,100}},
        {{6,99,81,111},{4,86,96,112},{3,37,36,61},{3,152,150,171},{2,210,193,184},{2,145,124,149}},
        {{7,83,107,111},{4,91,125,130},{3,175,155,147},{2,40,44,50},{2,205,174,162},{2,201,205,206}},
        {{11,38,35,32},{3,111,92,82},{2,160,132,126},{2,182,167,148},{2,176,167,160}},
        {{5,194,146,167},{4,169,146,180},{5,195,175,165},{2,217,176,135},{4,222,222,219}},
        {{10,232,183,130},{5,205,155,97},{3,240,210,164},{2,242,240,234}}
    };
    private static final int[] TARGET={SageScene.LUMINOUS_GOLD,SageScene.LOW_KEY_VIOLET,
        SageScene.MUTED_NEUTRAL,SageScene.DUAL_LIGHT_ROOM,SageScene.PASTEL_ROSE,
        SageScene.WARM_GOLD_ENSEMBLE};
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,boolean negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] group=PALETTES[family];int[][] bands=new int[20][];int k=0;
        for(int[] colour:group)for(int j=0;j<colour[0];j++)bands[k++]=colour;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] c=bands[band];int r=c[1],g=c[2],b=c[3];
            // The other texture and light populations remain when the important
            // complementary colour is removed, so the route must not activate.
            if(negative&&(family==0&&r-g>6&&b-g>10||
                family==1&&b-r>10||
                family==3&&r<65||family==4&&r-g>5&&b-g>8||
                family==5&&r-b>25))r=g=b=(r+g+b)/3+ (family==3?90:0);
            if(negative&&family==2&&g-r>8&&b-r>8){r=32;g=150;b=225;}
            int shift=d+variant*2;
            return Ultra.rgb(r+shift,g+shift,b+shift);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<TARGET.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,f,v,phase,h,false),w,0,0,w,w*4/3);
                assert got==TARGET[f]:"shared palette positive "+f+"/"+v+" got "+got;
                int neg=SageScene.classify(fixture(w,f,v,phase,h,true),w,0,0,w,w*4/3);
                assert neg!=TARGET[f]:"shared palette negative "+f+"/"+v+" got "+neg;
            }
        System.out.println("Shared portrait/material: 960 independent synthetic palette checks");
    }
}
