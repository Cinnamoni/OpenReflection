// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Moss, shadow teal, and lit fog; preserve genuine green rather than suppressing ink globally. */
final class ForestMistHueCheck {
    private static final int[][][] PALETTES={
        {{4,35,60,48},{3,55,105,88},{7,110,143,103},{3,190,211,183},{3,42,44,46}},
        {{6,35,60,48},{5,55,105,88},{5,110,143,103},{2,190,211,183},{2,42,44,46}}
    };
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int pos=0;for(int[] p:PALETTES[family])for(int j=0;j<p[0];j++)bands[pos++]=p;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] p=bands[band];int r=p[1],g=p[2],b=p[3];
            if(negative==1){r=g=b=(r+g+b)/3;}
            if(negative==2){r=Render.clip(r+95);g=Render.clip(g+95);b=Render.clip(b+95);}
            if(negative==3){r=35;g=55;b=105;}
            if(negative==4&&band<8){r=32;g=32;b=34;}
            int s=d+variant*2;return Ultra.rgb(Render.clip(r+s),Render.clip(g+s),Render.clip(b+s));
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<2;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int route=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert route==(f==0?SageScene.FOREST_MOSS_MIST:SageScene.FOREST_TEAL_MIST):"forest positive "+f+"/"+v+" got "+route;
                for(int n=1;n<=4;n++){int neg=SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3);
                    assert neg!=SageScene.FOREST_MOSS_MIST&&neg!=SageScene.FOREST_TEAL_MIST:"forest negative "+n;}
            }
        int t=Ultra.rgb(75,95,80);
        for(boolean teal:new boolean[]{false,true}){
            for(int s:new int[]{0,0xffffff,Ultra.rgb(210,150,92),Ultra.rgb(100,75,135)})
                assert SkipperHybrid.forestMistTarget(s,t,100,teal)==t;
            int c=Ultra.rgb(45,105,90);
            assert SkipperHybrid.forestMistTarget(c,t,0,teal)==t;
            assert (SkipperHybrid.forestMistTarget(c,t,100,teal)>>16&255)<(t>>16&255);
        }
        System.out.println("Forest mist hue: 800 synthetic palette cases and local protections");
    }
}
