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
    public static void main(String[] args){
        Panel[] local=OpenInk.tables(null);
        Panel originalNatural=OpenInk.styles(Studio.PAPER)[0];
        Panel[] offline=Prism.append(local,null),online=Prism.append(local,local[2]);
        int id=local.length+1;
        assert offline[id-1]==null&&online[id-1]==local[2];
        Panel prism=offline[id];
        assert prism==online[id];
        for(int i=0;i<local.length;i++)assert offline[i]==local[i];
        for(int i=0;i<256;i++){
            int grey=prism.mapped(0xff000000|i*65793);
            assert Cartoon.spread(grey>>16&255,grey>>8&255,grey&255)==0;
        }
        for(int c:Photo.palette)assert prism.mapped(c)==c;
        for(int c:new int[]{0xfff2c6ab,0xffffe7cd,0xffedbe99,0xffc04c46,0xff913034,0xffec4566,0xffbf66ba}){
            int a=originalNatural.mapped(c),b=prism.mapped(c);
            System.out.printf("%08x Natural %08x Prism %08x%n",c,a,b);
        }
        // Deepen midtones while preserving the steps in a neutral ramp.
        int prior=-1;
        for(int i=0;i<256;i+=4){
            int value=prism.mapped(Ultra.rgb(i,i,i))&255;
            assert value>prior:"neutral clipping at "+i;
            prior=value;
        }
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
                a+=red(originalNatural,c,mode);b+=red(prism,c,mode);
            }
            System.out.printf("Mode %d red coverage Natural %.2f%% Prism %.2f%%%n",mode,a/4,b/4);
            assert b>a+16;
        }
    }
}
