// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

final class PortraitPaletteCheck {
    private static int[] fixture(int w,int variant,int phase,boolean horizontal,boolean gold,int negative){
        int h=w*4/3;int[] p=new int[w*h];
        int[][] palette=new int[20][3];
        for(int band=0;band<20;band++)for(int d=0;d<3;d++){
            int r,g,b;
            if(gold){
                if(band<8){r=25+variant*2;g=25+variant*2;b=28+variant*2;}
                else if(band<12){r=18+variant*2;g=30+variant*2;b=70+variant*3;}
                else if(band<17){r=151+variant*3;g=70+variant*2;b=40+variant*2;}
                else if(band<19){r=218;g=158+variant*3;b=30+variant*2;}
                else {r=g=b=140;}
                if(negative==1&&band>=8&&band<12){r=g=b=30;}
                if(negative==2&&band<8){r=g=b=105;}
                if(negative==3&&band>=17&&band<19){r=150;g=50;b=24;}
                if(negative==4&&band>=12&&band<17){r=g=b=86;}
            }else{
                if(band<3){r=30+variant*2;g=29+variant*2;b=32+variant*2;}
                else if(band<10){r=173+variant*4;g=158+variant*4;b=168+variant*4;}
                else if(band<14){r=222;g=183+variant*3;b=170+variant*3;}
                else if(band<17){r=g=b=230;}
                else {r=118;g=49+variant*2;b=68+variant*2;}
                if(negative==1&&band>=3&&band<10){r=g=b=170;}
                if(negative==2&&band<3){r=g=b=120;}
                if(negative==3&&band>=10&&band<14){r=g=b=220;}
                if(negative==4&&band>=14&&band<17){r=65;g=145;b=50;}
            }
            palette[band][d]=Ultra.rgb(r+d,g+d,b+d);
        }
        if(horizontal){
            for(int y=0;y<h;y++){int band=(y+phase)%h*20/h;for(int x=0;x<w;x++)p[y*w+x]=palette[band][(x+y)%3];}
        }else{
            for(int y=0;y<3;y++)for(int x=0;x<w;x++)p[y*w+x]=palette[(x+phase)%w*20/w][(x+y)%3];
            for(int y=3;y<h;y++)System.arraycopy(p,(y%3)*w,p,y*w,w);
        }
        return p;
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horiz:new boolean[]{false,true})for(int phase=0;phase<4;phase++)for(boolean gold:new boolean[]{false,true}){
                int h=w*4/3,want=gold?SageScene.AMBER_CHARCOAL:SageScene.LAVENDER_BLOOM;
                int got=SageScene.classify(fixture(w,v,phase,horiz,gold,0),w,0,0,w,h);
                assert got==want:"portrait palette "+gold+" expected "+want+" got "+got;
                for(int neg=1;neg<=4;neg++)
                    assert SageScene.classify(fixture(w,v,phase,horiz,gold,neg),w,0,0,w,h)!=want:"negative palette "+gold+" "+neg;
            }
        System.out.println("Portrait palette expansion: 800 synthetic positive/negative tests passed at five scales, phases and orientations");
    }
}
