// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Near-neutral paper with warm ink, gold detail and muted tonal structure. */
final class PalePaperWarmInkCheck {
    private static final int[][][] PALETTES={
        {{12,245,242,237},{3,42,40,39},{2,207,150,90},{2,170,106,84},{1,150,147,142}},
        {{14,241,240,235},{2,224,172,108},{2,203,143,139},{1,151,148,143},{1,109,128,91}}
    };
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int k=0;
        for(int[] colour:PALETTES[family])for(int j=0;j<colour[0];j++)bands[k++]=colour;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] c=bands[band];int r=c[1],g=c[2],b=c[3];
            if(negative==1&&r-g>25)r=g=b=160;
            if(negative==2&&r>230&&g>230&&b>230)r=g=b=120;
            if(negative==3&&r>230&&g>230&&b>230){r=90;g=130;b=185;}
            if(negative==4&&r-g>5&&g-b>15){r=185;g=125;b=132;}
            int shift=d+variant*2;
            return Ultra.rgb(r+shift,g+shift,b+shift);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<PALETTES.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert got==SageScene.HIGH_KEY_MIXED:"pale paper warm ink positive "+f+"/"+v+" got "+got;
                for(int n=1;n<=4;n++){
                    int neg=SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3);
                    assert neg!=SageScene.HIGH_KEY_MIXED:"pale paper warm ink negative "+f+"/"+n+" got "+neg;
                }
            }
        System.out.println("Pale paper warm ink: 800 palette checks at five scales, orientations and phases");
    }
}
