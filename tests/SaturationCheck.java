// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

class SaturationCheck {
    public static void main(String[] args){
        Panel[] tables=OpenInk.tables(null);
        Panel base=Prism.base();
        assert tables.length==14&&tables[0]==base;
        assert SpectraLooks.slot(0)==-1&&SpectraLooks.slot(16)==tables.length&&SpectraLooks.slot(23)==6&&SpectraLooks.slot(24)==7;
        for(int id=1;id<=17;id++)if(id!=16)assert SpectraLooks.slot(id)==0;
        for(int t=1;t<tables.length;t++){
            if(t==6||t==7)continue;
            assert SpectraLooks.slot(t+17)==t;
            Panel result=tables[t];
            int different=0;
            for(int i=0;i<262144;i++){
                int c=Ultra.rgb((i>>12)*4,(i>>6&63)*4,(i&63)*4);
                int b=base.mapped(c);
                assert result.mapped(c)==SpectraLooks.style(t,b>>16&255,b>>8&255,b&255);
                assert result.choose(i)==base.choose(i);
                if(result.mapped(c)!=b)different++;
            }
            assert different>1000;
        }
    }
}
