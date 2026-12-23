// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Independent synthetic material mixtures for muted blue, high-key cool,
 * neutral textiles, warm-violet shadows, sage highlights and warm gold. */
final class ComplementaryLightCheck {
    private static final int[][][] PALETTES={
        {{12,90,98,112},{4,170,175,190},{2,35,42,65},{2,205,210,219}},
        {{6,150,180,207},{6,181,198,219},{7,234,234,232},{1,97,106,120}},
        {{4,38,36,39},{3,84,95,114},{6,135,137,141},{3,162,166,170},{2,178,160,154},{2,205,205,206}},
        {{10,40,37,43},{4,106,84,115},{4,171,129,123},{2,165,148,137}},
        {{4,142,155,133},{4,213,192,184},{3,195,205,219},{9,234,233,230}},
        {{4,42,41,40},{6,220,175,125},{5,164,135,127},{3,213,183,179},{2,235,217,191}}
    };
    private static final int[] TARGET={SageScene.MUTED_NEUTRAL,SageScene.COOL_SPECTRAL,
        SageScene.MUTED_NEUTRAL,SageScene.MUTED_NEUTRAL,SageScene.BRIGHT_SAGE_MATERIAL,SageScene.WARM_GOLD_ENSEMBLE};
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int family,int variant,int phase,boolean horizontal,boolean negative){
        int h=w*4/3;if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] group=PALETTES[family];int[][] bands=new int[20][];int k=0;
        for(int[] colour:group)for(int j=0;j<colour[0];j++)bands[k++]=colour;
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int[] c=bands[band];int r=c[1],g=c[2],b=c[3];
            if(negative&&(family==0&&b-r>20||family==1&&b-r>20||
                family==2&&r<65||family==3&&r-g>8&&r-b>8||
                family==4&&g-r>5&&g-b>5||family==5&&r-b>20))
                r=g=b=(r+g+b)/3+(family==2?90:0);
            int shift=d+variant*2;
            return Ultra.rgb(r+shift,g+shift,b+shift);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int f=0;f<TARGET.length;f++)
            for(int v=0;v<2;v++)for(boolean h:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int got=SageScene.classify(fixture(w,f,v,phase,h,false),w,0,0,w,w*4/3);
                assert got==TARGET[f]:"complementary light positive "+f+"/"+v+" got "+got;
                int neg=SageScene.classify(fixture(w,f,v,phase,h,true),w,0,0,w,w*4/3);
                assert neg!=TARGET[f]:"complementary light negative "+f+"/"+v+" got "+neg;
            }
        System.out.println("Complementary light: 960 synthetic palette checks across five scales, sampling phases and orientations");
    }
}
