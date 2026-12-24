// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Ideal and camera profiles use different coordinate bases. */
final class IdealToneCheck {
    private static int[] fixture(int w,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        return SceneFixture.bands(new int[w*h],w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            if(band<8){r=110;g=75;b=170;}
            else if(band<11){r=35;g=65;b=170;}
            else if(band<14){r=190;g=130;b=90;}
            else if(band<17){r=225;g=215;b=235;}
            else{r=30;g=25;b=45;}
            if(negative==1&&band<11){r=60;g=140;b=65;}
            if(negative==2&&band>=11&&band<14){r=100;g=90;b=145;}
            if(negative==3&&band>=14&&band<17){r=100;g=95;b=135;}
            if(negative==4&&band<11){r=25;g=22;b=42;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    private static Look look(int slot,int mode){
        Look q=new Look();Look.frameDefault(q,true);
        q.profile=Profile.ANIME;q.auto=false;q.mode=mode;
        q.selectTable(slot);q.finishControls(0,false);return q;
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3;
                int lift=IdealTone.lift(fixture(w,phase,horizontal,0),w,0,0,w,h);
                assert lift>=16&&lift<=24:"mixed violet and warm light "+lift;
                for(int neg=1;neg<=4;neg++)
                    assert IdealTone.lift(fixture(w,phase,horizontal,neg),w,0,0,w,h)==0:"negative "+neg;
            }
        int before=0;
        for(int y=0;y<=255;y++){
            int c=Ultra.rgb(y,y,y),t=IdealTone.targetInput(c,24);
            int v=t&255;
            assert v>=before:"non-monotone neutral ramp "+y;
            if(y<=66||y>=248)assert c==t;
            before=v;
        }
        Panel ideal=Skipper.ideal(),camera=Skipper.table();
        int slot=SpectraLooks.slot(Skipper.IDEAL),cameraSlot=SpectraLooks.slot(Skipper.ID);
        Panel[] bank=new Panel[slot+1];bank[slot]=ideal;bank[cameraSlot]=camera;
        int w=120,h=160;int[] src=fixture(w,0,false,0);
        src[0]=0xff000000;src[1]=0xffffffff;
        Look q=look(slot,SkipperHybrid.BALANCED);
        q.configureNeonScene(src,0,0,w,h,bank);
        byte[] tuned=q.renderColor(src.clone(),bank,Studio.PAPER),plain=ideal.raster(src.clone(),100,0);
        assert !Arrays.equals(tuned,plain);
        assert Vision.ink(tuned,0)==0&&Vision.ink(tuned,1)==1;
        for(int i=0;i<src.length;i++)
            if(Quality.luma(src[i])<64)assert Vision.ink(tuned,i)!=1;
        // Explicit Official/other modes and brightness override retain the
        // calibrated table's exact existing full-strength rendering.
        for(int mode:new int[]{Look.OFFICIAL,Look.ORDERED,ExperimentalDither.FIRST}){
            q=look(slot,mode);q.configureNeonScene(src,0,0,w,h,bank);
            assert Arrays.equals(plain,q.renderColor(src.clone(),bank,Studio.PAPER));
        }
        q=look(slot,SkipperHybrid.BALANCED);q.tableBrightness=5;
        q.configureNeonScene(src,0,0,w,h,bank);
        assert Arrays.equals(ideal.brightness(5).raster(src.clone(),100,0),q.renderColor(src.clone(),bank,Studio.PAPER));
        int[] control=fixture(w,0,false,1);
        q=look(slot,SkipperHybrid.BALANCED);q.configureNeonScene(control,0,0,w,h,bank);
        assert Arrays.equals(ideal.raster(control.clone(),100,0),q.renderColor(control.clone(),bank,Studio.PAPER));
        System.out.println("Ideal mixed illumination: 200 palette fixtures, monotonic tone, dark white guard, glints and native bypass");
    }
}
