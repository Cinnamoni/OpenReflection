// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

class SaturationCheck {
    public static void main(String[] args){
        Panel[] original=OpenInk.styles(Studio.PAPER), tables=OpenInk.tables(null);
        Panel base=Prism.base();
        assert tables.length==15;
        for(int t=0;t<tables.length;t++){
            Panel style=original[t],result=tables[t];
            int different=0;
            for(int i=0;i<262144;i++){
                int c=Ultra.rgb((i>>12)*4,(i>>6&63)*4,(i&63)*4);
                for(int k=0;k<3;k++){
                    int expected=(65*base.target(c,k)+35*style.target(c,k)+50)/100;
                    assert result.target(c,k)==expected;
                }
                assert result.choose(i)==style.choose(i);
                if(result.mapped(c)!=base.mapped(c))different++;
            }
            assert different>1000;
            for(int j=0;j<t;j++){
                boolean distinct=false;
                for(int i=0;i<262144&&!distinct;i++){
                    int c=Ultra.rgb((i>>12)*4,(i>>6&63)*4,(i&63)*4);
                    distinct=result.mapped(c)!=tables[j].mapped(c);
                }
                assert distinct;
            }
        }
    }
}
