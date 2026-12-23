// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Cool blue-violet backlighting, with neutral dark areas and restrained warm accents. */
final class CoolSpectralCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            boolean blue=band<(variant==0?8:10), violet=band>=10&&band<12;
            boolean dark=band>=12&&band<17, glint=band>=17&&band<19;
            if(blue){r=48;g=75;b=95;}
            else if(violet){r=108;g=82;b=126;}
            else if(dark){r=39;g=42;b=48;}
            else if(glint){r=218;g=221;b=232;}
            else {r=145;g=146;b=147;}
            if(negative==1&&blue){r=106;g=108;b=110;}
            if(negative==2&&blue){r=40;g=38;b=72;}
            if(negative==3&&dark){r=118;g=118;b=118;}
            if(negative==4&&glint){r=140;g=148;b=154;}
            if(negative==5&&band>=10&&band<12){r=190;g=91;b=75;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horiz:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int got=SageScene.classify(fixture(w,v,phase,horiz,0),w,0,0,w,h);
                assert got==SageScene.COOL_SPECTRAL:"cool spectral positive "+v+" got "+got;
                for(int neg=1;neg<=5;neg++)
                    assert SageScene.classify(fixture(w,v,phase,horiz,neg),w,0,0,w,h)!=SageScene.COOL_SPECTRAL:"cool spectral negative "+v+"/"+neg;
            }
        System.out.println("Cool spectral: 480 palette positive/negative cases across scales and orientations");
    }
}
