// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

class PrismCheck {
    static double red(Panel table,int c,int mode){
        int[] p=new int[300*400];
        Arrays.fill(p,c);
        Look s=new Look();
        Look.frameDefault(s,true);
        if(mode!=Look.BASE){s.mode=mode;s.auto=false;}
        byte[] packed=s.renderColor(p,new Panel[]{table},Studio.PAPER);
        int reds=0;
        for(int i=0;i<p.length;i++){
            int ink=Vision.ink(packed,i);
            assert p[i]==Photo.palette[ink];
            if(ink==3)reds++;
        }
        return reds*100./p.length;
    }
    static void brightness(Panel[] tables){
        for(Panel table:tables){
            assert table.brightness(0)==table;
            Panel dim=table.brightness(-5),lift=table.brightness(15);
            assert dim.compensate(0xff808080)==0xff7a7a7a;
            assert lift.compensate(0xff808080)==0xff939393;
            for(Panel p:new Panel[]{dim,lift}){
                assert p.compensate(-1)==-1&&p.compensate(0xff000000)==0xff000000;
                int c=0xff997755;
                assert p.mapped(c)==p.compensate(table.mapped(c));
                for(int k=0;k<3;k++)assert p.target(c,k)==(p.mapped(c)>>(16-8*k)&255);
            }
            int[] a=new int[120*160],b=new int[a.length];
            Arrays.fill(a,0xff889999);Arrays.fill(b,0xff889999);
            Look.applyTable(a,table);Look.applyTable(b,dim);
            assert a[0]!=b[0];
            for(int i=0;i<a.length;i++)assert b[i]==dim.compensate(a[i]);
        }
    }
    public static void main(String[] args){
        Panel[] local=OpenInk.tables(null);
        brightness(local);
        Panel[] offline=Prism.append(local,null),online=Prism.append(local,local[2]);
        int id=0;
        assert offline[local.length]==null&&online[local.length]==local[2];
        Panel prism=Prism.base();
        assert offline[id]==Dke133.TABLE&&online[id]==offline[id];
        for(int i=0;i<local.length;i++)assert offline[i]==local[i];
        for(int i=0;i<256;i++){
            int grey=prism.mapped(0xff000000|i*65793);
            assert Cartoon.spread(grey>>16&255,grey>>8&255,grey&255)==0;
        }
        for(int c:Photo.palette)assert prism.mapped(c)==c;
        for(int c:new int[]{0xfff2c6ab,0xffffe7cd,0xffedbe99,0xffc04c46,0xff913034,0xffec4566,0xffbf66ba}){
            int a=Panel.dawn().mapped(c),b=prism.mapped(c);
            System.out.printf("%08x Dawn %08x Prism %08x%n",c,a,b);
        }
        // Deepen midtones while preserving the steps in a neutral ramp.
        int prior=-1;
        for(int i=0;i<256;i+=4){
            int value=prism.mapped(Ultra.rgb(i,i,i))&255;
            assert value>prior:"neutral clipping at "+i;
            prior=value;
        }
        // Representative sky, horizon and ocean samples from a bright day.
        for(int c:new int[]{0xff41cfff,0xff26a7fe,0xff42bdf6}){
            int mapped=prism.mapped(c);
            assert (mapped&255)>235;
            assert (mapped>>8&255)<(c>>8&255)-40;
            assert (mapped>>16&255)<=(c>>16&255);
            int[] pixels=new int[300*400];
            Arrays.fill(pixels,c);
            Look look=new Look();
            Look.frameDefault(look,true);
            byte[] packed=look.renderColor(pixels,new Panel[]{prism},Studio.PAPER);
            int blues=0;
            for(int i=0;i<pixels.length;i++)if(Vision.ink(packed,i)==4)blues++;
            System.out.printf("Sky/water %08x -> %08x blue %.2f%%%n",c,mapped,100.*blues/pixels.length);
            assert blues>pixels.length/5;
        }
        assert Cartoon.distance(0xfff2fcfe,prism.mapped(0xfff2fcfe))<=10;
        // Muted pink petals should retain blue without excessive red.
        for(int c:new int[]{0xffb575b1,0xffc696be}){
            int petal=prism.mapped(c);
            int redGap=(petal>>16&255)-(petal>>8&255);
            assert redGap>10&&redGap<(c>>16&255)-(c>>8&255);
            assert (petal&255)>(petal>>8&255)+15;
        }
        int gold=prism.mapped(0xffecd16f);
        assert (gold>>16&255)>(gold>>8&255)&&(gold>>8&255)<205;
        int hair=prism.mapped(Ultra.rgb(82,65,60));
        assert (hair>>8&255)<54;
        int pink=prism.mapped(Ultra.rgb(223,191,181));
        assert (pink>>16&255)-(pink>>8&255)>45;
        double darkRed=red(prism,Ultra.rgb(106,42,44),Look.BASE);
        assert darkRed>20&&darkRed<50:"dark red coverage "+darkRed;
        int last=-1;
        for(int i=128;i<256;i+=4){
            int r=prism.mapped(Ultra.rgb(i,48,48))>>16&255;
            assert r>last:"red clipping at "+i;
            last=r;
        }
        for(int c:new int[]{0xfff2c6ab,0xffffe7cd,0xffedbe99})
            assert Cartoon.distance(c,prism.mapped(c))<=6;
        for(int mode:new int[]{Look.BASE,Look.REGIONAL,Look.ORDERED}){
            double a=0,b=0;
            for(int c:new int[]{0xffc04c46,0xff913034,0xffec4566,0xffb54040}){
                a+=red(Panel.dawn(),c,mode);b+=red(prism,c,mode);
            }
            System.out.printf("Mode %d red coverage Dawn %.2f%% Prism %.2f%%%n",mode,a/4,b/4);
            assert b>200;
        }
    }
}
