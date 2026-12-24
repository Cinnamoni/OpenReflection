// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Mixed pale cyan daylight, turquoise reflections, lavender and warm material. */
final class BrightCoastalLightCheck {
    private static final int[][][] PALETTES={
        {{5,166,205,248},{4,110,170,190},{5,232,229,232},{4,228,198,185},{2,170,156,198}},
        {{5,161,203,247},{4,114,173,194},{5,235,232,235},{4,231,199,188},{2,174,158,199}}
    };
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int at=0;for(int[] p:PALETTES[family])for(int j=0;j<p[0];j++)bands[at++]=p;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] p=bands[band];int r=p[1],g=p[2],b=p[3];
            if(negative==1){r=g=b=(r+g+b)/3;}
            if(negative==2){r/=2;g/=2;b/=2;}
            if(negative==3){r=30;g=143;b=182;}
            if(negative==4&&b>r+10){r=g=b=215;}
            int s=d+variant*2;return Ultra.rgb(Render.clip(r+s),Render.clip(g+s),Render.clip(b+s));
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<2;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int actual=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert actual==SageScene.BRIGHT_COASTAL_LIGHT:"coastal positive "+f+" "+actual;
                for(int n=1;n<=4;n++)assert SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3)!=SageScene.BRIGHT_COASTAL_LIGHT:"coastal negative "+n;
            }
        int t=Ultra.rgb(123,154,180);
        for(int s:new int[]{0,0xffffff,Ultra.rgb(220,160,150),Ultra.rgb(155,135,180),Ultra.rgb(80,150,55)})
            assert SkipperHybrid.coastalReflectionTarget(s,t,100)==t:"non-cyan untouched";
        int c=Ultra.rgb(96,160,186);
        assert SkipperHybrid.coastalReflectionTarget(c,t,0)==t;
        int result=SkipperHybrid.coastalReflectionTarget(c,t,100);
        assert (result>>16&255)<(t>>16&255)&&(result&255)>(t&255);
        System.out.println("Bright coastal light: 800 palette cases and local target safeguards");
    }
}
