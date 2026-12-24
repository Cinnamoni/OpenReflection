// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Golden mixed illumination and cool structural shadows, not blue-free wicker. */
final class MixedWarmCoolShadowCheck {
    private static final int[][][] PALETTES={
        {{5,62,57,82},{3,101,80,116},{5,198,129,108},{3,245,196,137},{2,216,210,210},{2,124,120,168}},
        {{4,59,54,86},{4,95,77,107},{4,184,123,100},{4,236,190,135},{2,214,207,203},{2,127,123,174}}
    };
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int pos=0;for(int[] p:PALETTES[family])for(int j=0;j<p[0];j++)bands[pos++]=p;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] p=bands[band];int r=p[1],g=p[2],b=p[3];
            if(negative==1){r=g=b=(r+g+b)/3;}
            if(negative==2&&b>r){r=b+10;g=b;b-=10;}
            if(negative==3&&r>g&&g>b){r=g=b=160;}
            if(negative==4){r=Render.clip(r+85);g=Render.clip(g+85);b=Render.clip(b+85);}
            int s=d+variant*2;return Ultra.rgb(Render.clip(r+s),Render.clip(g+s),Render.clip(b+s));
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<PALETTES.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int actual=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert actual==SageScene.WARM_GOLD:"mixed shadow positive "+f+" "+v+" got "+actual;
                for(int n=1;n<=4;n++)assert SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3)!=SageScene.WARM_GOLD:"mixed shadow negative "+n;
            }
        System.out.println("Mixed warm/cool shadows: 800 synthetic palette cases");
    }
}
