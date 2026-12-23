// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

final class NightLanternCheck {
    // Vary luminance, hue, phase and band orientation independently.
    // One JVM per task. Each generator overwrites every pixel before use.
    private static int[] scratch = new int[0];
    private static int[] buffer(int size) {
        if (scratch.length != size) scratch = new int[size];
        return scratch;
    }

    private static int[] fixture(int w,int v,int phase,boolean horizontal,int negative){
        int h=w*4/3;int[] p=buffer(w*h);
        int[][] colours=new int[20][3];
        for(int band=0;band<20;band++)for(int d=0;d<3;d++){
            int r,g,b;
            if(band<5){r=8+v*3;g=10+v*3;b=42+v*5;}
            else if(band<10){r=27+v*3;g=38+v*3;b=79+v*5;}
            else if(band<13){r=26+v*2;g=25+v*2;b=30+v*2;}
            else if(band<16){r=153+v*6;g=53+v*3;b=24+v*3;}
            else if(band<18){r=218+v*5;g=135+v*4;b=28+v*3;}
            else {r=66+v*3;g=78+v*3;b=125+v*4;}
            if(negative==1&&band<10){r=g=b=28;}
            if(negative==2&&band>=13&&band<18){r=25;g=38;b=77;}
            if(negative==3&&band<13){r=156;g=150;b=165;}
            if(negative==4&&band>=13&&band<18){r=180;g=30;b=35;}
            if(negative==5&&band>=18){r=44;g=148;b=40;}
            if(negative==6&&band>=18){r=g=b=230;}
            colours[band][d]=Ultra.rgb(r+d,g+d,b+d);
        }
        int[] row=new int[w];
        if(horizontal){
            for(int y=0;y<h;y++){
                int band=(y+phase)%h*20/h;
                for(int x=0;x<w;x++)row[x]=colours[band][(x+y)%3];
                System.arraycopy(row,0,p,y*w,w);
            }
        }else{
            for(int y=0;y<3;y++)for(int x=0;x<w;x++)
                p[y*w+x]=colours[(x+phase)%w*20/w][(x+y)%3];
            for(int y=3;y<h;y++)System.arraycopy(p,(y%3)*w,p,y*w,w);
        }
        return p;
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<3;v++)
            for(boolean horiz:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int scene=SageScene.classify(fixture(w,v,phase,horiz,0),w,0,0,w,h);
                assert scene==SageScene.NIGHT_LANTERN:"night lantern positive "+v+" class "+scene;
                for(int neg=1;neg<=6;neg++)
                    assert SageScene.classify(fixture(w,v,phase,horiz,neg),w,0,0,w,h)!=SageScene.NIGHT_LANTERN:"night lantern negative "+neg;
            }
        int w=300,h=400,slot=SpectraLooks.slot(Skipper.ID);
        int[] src=fixture(w,1,0,false,0),p=src.clone();
        Look look=new Look();Look.frameDefault(look,true);look.profile=Profile.ANIME;look.auto=false;
        look.mode=SkipperHybrid.BALANCED;look.selectTable(slot);look.finishControls(0,false);
        Panel[] tables=new Panel[slot+1];tables[slot]=Skipper.table();
        look.configureNeonScene(src,0,0,w,h,tables);
        assert look.sageSceneActive()&&!look.diffusedLightActive()&&look.preparationProfile()==Profile.ANIME;
        look.preparationProfile().prepare(p,0,0,w,h,0,0);
        byte[] raw=look.renderColor(p,tables,Studio.PAPER);
        int white=0,black=0,blue=0,red=0,gold=0;
        for(int y=15;y<h-15;y++)for(int x=6;x<w-6;x++){
            int ink=Vision.ink(raw,y*w+x);
            if(x<w*13/20-4&&ink==1)white++;
            if(x<w*5/20-4&&ink==0)black++;
            if(x>w*5/20+4&&x<w*10/20-4&&ink==4)blue++;
            if(x>w*13/20+4&&x<w*16/20-4&&ink==3)red++;
            if(x>w*16/20+4&&x<w*18/20-4&&ink==2)gold++;
        }
        assert white==0&&black>0&&blue>0&&red>0&&gold>0:"preserve black, blue relief, red and gold without shadow paper";
        look.tableBrightness=-5;look.configureNeonScene(src,0,0,w,h,tables);
        assert !look.sageSceneActive():"manual table brightness must retain original behavior";
        System.out.println("Night lighting: 840 palette families across scale, phase and orientation, packed pigment and override checks passed");
    }
}
