// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

class InstalledTableCheck {
    private static void checkImport(byte[] data) throws java.io.IOException {
        java.io.File dir=java.nio.file.Files.createTempDirectory("bin-lut").toFile();
        try {
            Panel p=PlusPack.install(dir,new java.io.ByteArrayInputStream(data));
            assert p.usesVerifiedGrid();
            assert SpectraLooks.slot(32)==SpectraLooks.STANDARD_PLUS;
            assert SpectraLooks.slot(35)==SpectraLooks.names.length+3;
            int[] order={0,1,2,3,5,4};
            for(int n=0;n<262144;n++){
                assert p.choose(n)==order[data[50+3*262144+n]];
                int rgb=((n>>12)*255/63<<16)|((n>>6&63)*255/63<<8)|((n&63)*255/63);
                for(int k=0;k<3;k++)assert p.target(rgb,k)==(data[50+3*n+k]&255);
            }
            byte[] invalid=data.clone();
            invalid[0]='X';
            reject(dir,invalid);
            invalid[0]='E';
            invalid[invalid.length-1]=6;
            reject(dir,invalid);
            reject(dir,Arrays.copyOf(data,data.length-1));
            reject(dir,Arrays.copyOf(data,data.length+1));
            assert Arrays.equals(data,java.nio.file.Files.readAllBytes(new java.io.File(dir,PlusPack.NAME).toPath()));
            assert PlusPack.load(dir).mapped(0x765432)==p.mapped(0x765432);
            PlusPack.remove(dir);
            assert PlusPack.load(dir)==null;
        } finally {
            PlusPack.remove(dir);
            java.nio.file.Files.delete(dir.toPath());
        }
    }
    private static void reject(java.io.File dir,byte[] bytes) throws java.io.IOException {
        try {
            PlusPack.install(dir,new java.io.ByteArrayInputStream(bytes));
            throw new AssertionError("Invalid LUT accepted");
        } catch(java.io.IOException expected){}
    }
    public static void main(String[] args) throws java.io.IOException {
        // Generated fixture only. No vendor bytes required by the tests.
        int n=1<<18;
        byte[] bytes=new byte[50+4*n];
        int[] order={0,1,2,3,5,4};
        for(int i=0;i<6;i++)for(int j=0;j<3;j++)bytes[32+3*i+j]=(byte)(i*34+j);
        for(int i=0;i<n;i++){
            for(int j=0;j<3;j++)bytes[50+3*i+j]=(byte)(i+7*j);
            bytes[50+3*n+i]=(byte)(i%6);
        }
        java.nio.ByteBuffer.wrap(bytes).order(java.nio.ByteOrder.LITTLE_ENDIAN)
            .putInt(0x31344945).putInt(1).putInt(6).putInt(18).putInt(3*n).putInt(n);
        checkImport(bytes);
        Panel table=Panel.fromEI41(bytes);
        for(int i=0;i<6;i++)for(int j=0;j<3;j++)assert table.component(order[i],j)==i*34+j;
        for(int i=0;i<n;i++){
            int rgb=Ultra.rgb(i>>12<<2,(i>>6&63)<<2,(i&63)<<2);
            assert table.choose(i)==order[i%6];
            for(int j=0;j<3;j++)assert table.target(rgb,j)==((i+7*j)&255);
        }
        Look settings=new Look();
        Look.frameDefault(settings,true);
        Panel[] local=OpenInk.tables(null);
        Panel[] bank=Prism.append(local,table);
        int slot=SpectraLooks.slot(33);
        assert Prism.append(local,null)[slot]==null;
        assert bank[SpectraLooks.slot(16)]==table;
        Panel enhanced=bank[slot];
        assert SpectraLooks.label(slot,bank).equals("Enhanced Official");
        for(int i=0;i<6;i++)for(int j=0;j<3;j++)
            assert enhanced.component(i,j)==table.component(i,j);
        for(int i=0;i<n;i++){
            int c=Ultra.rgb((i>>12)*255/63,(i>>6&63)*255/63,(i&63)*255/63);
            assert enhanced.mapped(c)==table.mapped(c);
            assert enhanced.choose(i)==table.choose(i);
        }
        // Identity cube exercises all three axes and uneven grid intervals.
        byte[] ramp=bytes.clone();
        for(int i=0;i<n;i++)for(int j=0;j<3;j++)
            ramp[50+3*i+j]=(byte)(((i>>(12-6*j))&63)*255/63);
        Panel original=Panel.fromEI41(ramp),smoothRamp=original.enhancedOfficial();
        int levels=0,previous=-1;
        for(int i=0;i<256;i++){
            int rgb=Ultra.rgb(i,255-i,(i*73)&255);
            assert smoothRamp.mapped(rgb)==rgb;
            int red=original.mapped(rgb)>>16&255;
            if(previous!=red)levels++;
            previous=red;
        }
        assert levels==64;
        assert smoothRamp.brightness(-5).mapped(0xff808080)==0xff7a7a7a;
        // Only the far corner is lit. Its weight at the midpoint is 1/8.
        Arrays.fill(ramp,50,50+3*n,(byte)0);
        ramp[50+3*(4096+64+1)]=(byte)240;
        assert Panel.fromEI41(ramp).enhancedOfficial().mapped(0xff020202)==0xff1e0000;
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
        settings.selectTable(SpectraLooks.slot(34));
        assert settings.selectedTable(bank)==Dke133.TABLE;
        settings.tableBrightness=1;
        assert Arrays.equals(Dke133.TABLE.brightness(1).raster(pixels.clone(),100,0),
            settings.renderColor(pixels.clone(),bank,Studio.PAPER));
        settings.tableBrightness=0;
        settings.selectTable(slot);
        assert Arrays.equals(enhanced.raster(pixels.clone(),100,0),settings.renderColor(pixels.clone(),bank,Studio.PAPER));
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
