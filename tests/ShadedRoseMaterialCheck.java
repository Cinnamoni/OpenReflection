// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Shaded rose fabric and neutral trim, with hue/luminance negative controls. */
final class ShadedRoseMaterialCheck {
    private static final int[][][] PALETTES={
        {{4,154,91,113},{3,104,82,114},{3,143,110,125},{3,210,181,179},{3,150,170,200},{4,222,218,222}},
        {{4,169,75,122},{3,130,80,155},{3,152,115,130},{3,210,181,179},{3,150,170,200},{4,235,225,229}}
    };
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] bands=new int[20][];int k=0;for(int[] c:PALETTES[family])for(int j=0;j<c[0];j++)bands[k++]=c;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] c=bands[band];int r=c[1],g=c[2],b=c[3];
            if(negative==1){r=g=b=(r+g+b)/3;}
            if(negative==2&&r>g&&b>g){r+=80;g+=80;b+=80;}
            if(negative==3&&r>g&&b>g){b=g-15;}
            if(negative==4&&band<7){r=34;g=103;b=69;}
            int shift=d+variant*2;return Ultra.rgb(Render.clip(r+shift),Render.clip(g+shift),Render.clip(b+shift));
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<PALETTES.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,f,v,phase,h,0),w,0,0,w,w*4/3);
                assert got==(f==0?SageScene.MUTED_SHADED_ROSE:SageScene.SHADED_ROSE):"shaded material positive "+f+"/"+v+" got "+got;
                for(int n=1;n<=4;n++){
                    int neg=SageScene.classify(fixture(w,f,v,phase,h,n),w,0,0,w,w*4/3);
                    assert neg!=SageScene.SHADED_ROSE&&neg!=SageScene.MUTED_SHADED_ROSE:"shaded material negative "+f+"/"+n+" got "+neg;
                }
            }
        for(boolean muted:new boolean[]{false,true}){
            int t=Ultra.rgb(120,86,101);
            assert SkipperHybrid.roseFabricTarget(Ultra.rgb(135,87,115),t,0,muted)==t;
            assert SkipperHybrid.roseFabricTarget(0,t,100,muted)==t;
            assert SkipperHybrid.roseFabricTarget(0xffffff,t,100,muted)==t;
            assert SkipperHybrid.roseFabricTarget(Ultra.rgb(45,140,65),t,100,muted)==t;
            int z=SkipperHybrid.roseFabricTarget(Ultra.rgb(135,87,115),t,100,muted);
            assert (z&255)>(t&255):"violet compensation";
        }
        System.out.println("Shaded rose material: 800 palette cases and local target safeguards");
    }
}
