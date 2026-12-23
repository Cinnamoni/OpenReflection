// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Reusable low-key forest/teal palette, not a particular image layout. */
final class ForestMistCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int v,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        if(scratch.length!=w*h)scratch=new int[w*h];
        int[][] rgb=new int[20][3];
        for(int band=0;band<20;band++)for(int d=0;d<3;d++){
            int r,g,b;
            boolean dark=band<(v==0?8:5),green=band>=(v==0?8:13)&&band<(v==0?12:17),teal=v==0?band==17:band>=5&&band<13;
            boolean pale=band>=(v==0?18:19);
            if(dark){r=28+v*4;g=30+v*4;b=32+v*4;}
            else if(green){r=78+v*3;g=122+v*3;b=42+v*3;}
            else if(teal){r=30+v*3;g=65+v*3;b=56+v*3;}
            else if(pale){r=224;g=228;b=220;}
            else {r=122;g=125;b=121;}
            if(negative==1&&dark){r=g=b=135;}
            if(negative==2&&green){r=g=b=104;}
            if(negative==3&&band>=5&&band<12){r=g=b=215;}
            if(negative==4&&dark&&band<2){r=8;g=16;b=46;}
            if(negative==5&&band>=18){r=213;g=154;b=124;}
            rgb[band][d]=Ultra.rgb(r+d,g+d,b+d);
        }
        if(horizontal){
            for(int y=0;y<h;y++){
                int band=(y+phase)%h*20/h;
                for(int x=0;x<w;x++)scratch[y*w+x]=rgb[band][(x+y)%3];
            }
        }else{
            for(int y=0;y<3;y++)for(int x=0;x<w;x++)scratch[y*w+x]=rgb[(x+phase)%w*20/w][(x+y)%3];
            for(int y=3;y<h;y++)System.arraycopy(scratch,(y%3)*w,scratch,y*w,w);
        }
        return scratch;
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horiz:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int got=SageScene.classify(fixture(w,v,phase,horiz,0),w,0,0,w,h);
                assert got==SageScene.DUAL_LIGHT_ROOM:"forest positive "+v+" got "+got;
                for(int neg=1;neg<=5;neg++)
                    assert SageScene.classify(fixture(w,v,phase,horiz,neg),w,0,0,w,h)!=SageScene.DUAL_LIGHT_ROOM:"forest negative "+v+"/"+neg;
            }
        System.out.println("Forest mist: 480 palette positive and negative cases at five scales, phase and orientation");
    }
}
