// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Low-chroma warm/cool and neutral surface families across sample phases. */
final class MutedNeutralCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int v,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            boolean dark=band<(v==0?10:3),mid=band>=(v==0?10:3)&&band<(v==0?16:12);
            boolean earth=band>=(v==0?16:12)&&band<(v==0?18:16);
            if(dark){r=27;g=26;b=24;}
            else if(mid){r=v==0?75:122;g=v==0?90:124;b=v==0?102:119;}
            else if(earth){r=132;g=116;b=103;}
            else {r=222;g=223;b=220;}
            if(negative==1&&earth){r=g=b=125;}
            if(negative==2&&dark){r=g=b=145;}
            if(negative==3&&mid){r=40;g=115;b=210;}
            if(negative==4&&!dark&&!mid&&!earth){r=g=b=140;}
            if(negative==5&&mid){r=82;g=63;b=113;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horiz:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int got=SageScene.classify(fixture(w,v,phase,horiz,0),w,0,0,w,h);
                assert got==SageScene.MUTED_NEUTRAL:"muted neutral positive "+v+" got "+got;
                for(int neg=1;neg<=5;neg++)
                    assert SageScene.classify(fixture(w,v,phase,horiz,neg),w,0,0,w,h)!=SageScene.MUTED_NEUTRAL:"muted neutral negative "+v+"/"+neg;
            }
        System.out.println("Muted neutral: 480 palette positive and negative cases at five scales, phase and orientation");
    }
}
