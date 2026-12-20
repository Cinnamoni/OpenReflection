// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

class InstalledTableCheck {
    public static void main(String[] args){
        // Generated fixture only. No vendor bytes required by the tests.
        int n=1<<18;
        byte[] bytes=new byte[50+4*n];
        int[] order={0,1,2,3,5,4};
        for(int i=0;i<6;i++)for(int j=0;j<3;j++)bytes[32+3*i+j]=(byte)(i*34+j);
        for(int i=0;i<n;i++){
            for(int j=0;j<3;j++)bytes[50+3*i+j]=(byte)(i+7*j);
            bytes[50+3*n+i]=(byte)(i%6);
        }
        Panel table=Panel.fromEI41(bytes);
        for(int i=0;i<6;i++)for(int j=0;j<3;j++)assert table.component(order[i],j)==i*34+j;
        for(int i=0;i<n;i++){
            int rgb=Ultra.rgb(i>>12<<2,(i>>6&63)<<2,(i&63)<<2);
            assert table.choose(i)==order[i%6];
            for(int j=0;j<3;j++)assert table.target(rgb,j)==((i+7*j)&255);
        }
        Look settings=new Look();
        Look.frameDefault(settings,true);
        Panel[] bank=OpenInk.tables(null);
        bank=Arrays.copyOf(bank,bank.length+1);
        bank[bank.length-1]=table;
        settings.selectEditorProfile(Profile.values().length+1,0);
        assert !settings.baselineMode();
        settings.selectEditorProfile(Profile.values().length+2,0);
        settings.selectTable(SpectraLooks.slot(16));
        assert settings.baselineMode()&&settings.selectedTable(bank)==table;
        assert settings.strength==100&&settings.edges()==0;
        int[] pixels=new int[120*160];
        for(int i=0;i<pixels.length;i++)pixels[i]=0xff000000|(i*78233&0xffffff);
        assert Arrays.equals(table.raster(pixels.clone(),100,0),settings.renderColor(pixels.clone(),bank,Studio.PAPER));
        int picker=ExtraDither.colour.length+8+Serpentine.names.length;
        settings.selectEditorProfile(0,picker);
        assert settings.officialDither();
        settings.strength=0;settings.sharp=settings.adaptiveSharp=80;
        settings.setEdges(90);settings.smartStrength=true;
        settings.finishControls(1,true);
        assert settings.strength==100&&settings.sharp==0&&settings.adaptiveSharp==0;
        assert settings.edges()==0&&!settings.smartStrength;
        assert Arrays.equals(table.raster(pixels.clone(),100,0),settings.renderColor(pixels.clone(),bank,Studio.PAPER));
        settings.selectTable(-1);
        assert Arrays.equals(Panel.mappedTargets().raster(pixels.clone(),100,0),settings.renderColor(pixels.clone(),bank,Studio.PAPER));
        settings.selectEditorProfile(Profile.MANGA.ordinal()+1,ExtraDither.mono.length+8+Serpentine.names.length);
        assert settings.officialDither();
        for(byte code:settings.renderColor(pixels.clone(),bank,Studio.PAPER))assert (code&0xee)==0;
        settings.selectEditorProfile(0,ExtraDither.colour.length);
        settings.sharp=40;settings.adaptiveSharp=18;settings.setEdges(75);
        settings.finishControls(0,true);
        assert settings.edges()==0&&settings.sharp==40&&settings.adaptiveSharp==18;
        settings.adaptiveSharp=0;
        byte[] free=settings.renderColor(pixels.clone(),bank,Studio.PAPER);
        settings.finishControls(1,false);
        assert settings.edges()>0&&settings.sharp==0&&settings.adaptiveSharp==0;
        assert !Arrays.equals(free,settings.renderColor(pixels.clone(),bank,Studio.PAPER));
        byte[] smooth=settings.renderColor(pixels.clone(),bank,Studio.PAPER);
        settings.finishControls(1,true);
        assert !Arrays.equals(smooth,settings.renderColor(pixels.clone(),bank,Studio.PAPER));
        settings.finishControls(0,true);
        assert settings.detailEdge==70&&settings.edges()==0;
        assert !Arrays.equals(smooth,settings.renderColor(pixels.clone(),bank,Studio.PAPER));
        bytes[bytes.length-1]=6;
        try{Panel.fromEI41(bytes);throw new AssertionError();}catch(IllegalArgumentException expected){}
        try{Panel.fromEI41(new byte[10]);throw new AssertionError();}catch(IllegalArgumentException expected){}
        System.out.println("Synthetic EI41 ordering, 64-cube mapping and single-pass default rendering passed");
    }
}
