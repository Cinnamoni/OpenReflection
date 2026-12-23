// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Daylight cyan-sky/foliage classification and independent rich cyan packing. */
final class CyanSkyCityCheck {
    private static int[] scratch=new int[0];
    private static int[] fixture(int w,int variant,int phase,boolean horizontal,int negative){
        int h=w*4/3;
        if(scratch.length!=w*h)scratch=new int[w*h];
        return SceneFixture.bands(scratch,w,h,phase,horizontal,(band,d)->{
            int r,g,b;
            if(band<11){r=variant==0?130:85;g=190;b=variant==0?220:235;}
            else if(band<13){r=100;g=155;b=95;}
            else if(band<15){r=g=b=38;}
            else if(band<18){r=170;g=140;b=110;}
            else {r=225;g=230;b=232;}
            if(negative==1&&band<11){r=18;g=24;b=54;}
            if(negative==2&&band>=11&&band<13){r=g=b=135;}
            if(negative==3&&band<11){r=220;g=155;b=75;}
            if(negative==4&&band>=7&&band<11){r=g=b=155;}
            return Ultra.rgb(r+d,g+d,b+d);
        });
    }
    public static void main(String[] args){
        for(int w:new int[]{120,150,300,600,1200})for(int v=0;v<2;v++)
            for(boolean horizontal:new boolean[]{false,true})for(int phase=0;phase<4;phase++){
                int h=w*4/3,got=SageScene.classify(fixture(w,v,phase,horizontal,0),w,0,0,w,h);
                assert got==SageScene.CYAN_SKY_CITY:"cyan sky positive "+v+" got "+got;
                for(int neg=1;neg<=4;neg++){
                    got=SageScene.classify(fixture(w,v,phase,horizontal,neg),w,0,0,w,h);
                    assert got!=SageScene.CYAN_SKY_CITY:"cyan sky negative "+v+"/"+neg;
                }
            }
        int w=120,h=w*4/3;
        int[] source=fixture(w,1,0,false,0),pixels=new int[source.length];
        byte[] raw=new byte[source.length/2];
        for(int i=0;i<source.length;i++){
            pixels[i]=Photo.palette[4];
            raw[i/2]|=(byte)(Photo.codes[4]<<((1-i%2)*4));
        }
        byte[] old=raw.clone();int[] before=pixels.clone();Panel panel=Skipper.table();
        DualNeon.applyRichCyan(source,pixels,raw,w,0,panel);
        assert java.util.Arrays.equals(old,raw)&&java.util.Arrays.equals(before,pixels):"strength zero";
        DualNeon.applyRichCyan(source,pixels,raw,w,100,panel);
        assert !java.util.Arrays.equals(old,raw):"cyan recipe did not change";
        for(int i=0;i<source.length;i++){
            int ink=Vision.ink(raw,i);
            assert ink>=0&&ink<6&&pixels[i]==Photo.palette[ink]:"cyan packing";
            if(Quality.luma(source[i])<50)assert ink==4:"dark unselected region changed";
        }
        System.out.println("Cyan sky city: 400 palette checks, strength and packing");
    }
}
