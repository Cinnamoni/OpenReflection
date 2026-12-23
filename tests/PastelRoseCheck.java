// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Pale rose/violet textiles and warm highlights across image compositions. */
final class PastelRoseCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int v,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            boolean rose=band<(v==0?7:6);
            boolean violet=band>=(v==0?7:6)&&band<(v==0?12:9);
            boolean blue=band>=(v==0?12:9)&&band<(v==0?15:10);
            if(rose){r=v==0?217:229;g=v==0?166:187;b=v==0?185:205;}
            else if(violet){r=169;g=144;b=201;}
            else if(blue){r=113;g=146;b=194;}
            else {r=223;g=222;b=223;}
            if(negative==1&&rose){r=g=b=182;}
            if(negative==2&&(violet||rose)){b=g-1;}
            if(negative==3&&rose){r=228;g=181;b=114;}
            if(negative==4&&band<5){r=31;g=31;b=39;}
            if(negative==5&&!violet&&!blue){if(rose){r=190;g=155;b=170;}else r=g=b=133;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horiz:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int got=SageScene.classify(fixture(w,v,phase,horiz,0),w,0,0,w,h);
                assert got==SageScene.PASTEL_ROSE:"pastel rose positive "+v+" got "+got;
                for(int neg=1;neg<=5;neg++)
                    assert SageScene.classify(fixture(w,v,phase,horiz,neg),w,0,0,w,h)!=SageScene.PASTEL_ROSE:"pastel rose negative "+v+"/"+neg;
            }
        System.out.println("Pastel rose: 480 palette positive/negative cases at five scales, phases and orientation");
    }
}
