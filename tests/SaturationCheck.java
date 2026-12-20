// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

class SaturationCheck {
    public static void main(String[] args){
        Panel[] tables=OpenInk.tables(null);
        Panel base=Dke133.TABLE;
        assert tables.length==16&&tables[0]==base;
        assert SpectraLooks.slot(0)==-1&&SpectraLooks.slot(16)==tables.length&&SpectraLooks.slot(23)==6&&SpectraLooks.slot(24)==7;
        for(int id=0;id<tables.length;id++){
            Panel p=tables[id];
            assert p.measuredInks()==(id!=SpectraLooks.STANDARD_PLUS);
            assert p.brightness(1).measuredInks()==p.measuredInks();
            for(int k=0;k<6;k++)for(int channel=0;channel<3;channel++)
                assert p.component(k,channel)==(id==15?Prism.base():base).component(k,channel);
        }
        Panel skin=tables[14];
        for(int c:new int[]{0xff684537,0xffbe8466,0xffedbdac})
            assert skin.mapped(c)!=base.mapped(c):Integer.toHexString(c);
        for(int c:new int[]{0xff808080,0xff41cfff,0xff428346,0xffff0000,-1})
            assert skin.mapped(c)==base.mapped(c);
        int[] sample=new int[1200*1600];
        for(int rows:new int[]{200,280}){
            java.util.Arrays.fill(sample,0xff41cfff);
            java.util.Arrays.fill(sample,0,1200*rows,0xff684537);
            assert SmartImage.suggest(sample,0,0,1200,1600,false).get(0).get("skinNatural").equals(rows>240);
        }
        for(int id=1;id<=17;id++)if(id!=16)assert SpectraLooks.slot(id)==tables.length+2;
        assert SpectraLooks.slot(34)==0;
        assert SpectraLooks.label(0,tables).equals("Standard");
        assert SpectraLooks.label(SpectraLooks.slot(1),tables).equals("Legacy");
        assert SpectraLooks.label(SpectraLooks.slot(32),tables).equals("Legacy+");
        for(int t=1;t<tables.length;t++){
            if(t==6||t==7)continue;
            assert SpectraLooks.slot(t+17)==t;
            Panel result=tables[t];
            int different=0;
            for(int i=0;i<262144;i++){
                int c=Ultra.rgb((i>>12)*255/63,(i>>6&63)*255/63,(i&63)*255/63);
                int b=base.mapped(c);
                if(t==SpectraLooks.STANDARD_PLUS){
                    int r=(i>>12)*255/63,g=(i>>6&63)*255/63,blue=(i&63)*255/63;
                    assert result.mapped(Ultra.rgb(r,g,blue))==Prism.target(r,g,blue,true);
                }else assert result.mapped(c)==SpectraLooks.style(t,b>>16&255,b>>8&255,b&255);
                assert result.choose(i)==(t==SpectraLooks.STANDARD_PLUS?Prism.base():base).choose(i);
                if(result.mapped(c)!=b)different++;
            }
            assert different>1000;
        }
    }
}
