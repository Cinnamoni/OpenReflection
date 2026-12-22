// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;
class InkThreeCheck {
    public static void main(String[] args) {
        double[] red=InkThree.lab(255,0,0);
        assert Math.abs(red[0]-.627955)<.00001 && Math.abs(red[1]-.224863)<.00001;
        String[] names=SpectraLooks.labels();
        int id=5;
        assert id==5 && names[id].equals("Night Glow");
        Panel[] tables=OpenInk.tables(null);
        Panel p=tables[id];
        for(int i=0;i<256;i++){
            int grey=p.mapped(i*65793);
            assert Math.abs((grey&255)-(grey>>8&255))<=5 && Math.abs((grey&255)-(grey>>16&255))<=5:Integer.toHexString(grey);
        }
        int[] strip=new int[120*160];
        for(int i=0;i<strip.length;i++)strip[i]=i%120<20?0xffaa00dd:0xff88898a;
        p.raster(strip,100,0);
        for(int i=0;i<strip.length;i++)if(i%120>=20)
            assert strip[i]==Photo.palette[0]||strip[i]==Photo.palette[1];
        int violet=p.mapped(0xff9940ca);
        assert (violet&255)>(violet>>16&255)&&(violet>>16&255)>(violet>>8&255);
        assert violet!=tables[0].mapped(0xff9940ca);
        int skin=p.mapped(0xffd49880);
        assert (skin>>16&255)>(skin>>8&255)&&(skin>>8&255)>(skin&255);
        int[] chart=Arrays.copyOf(Studio.PAPER,51);
        for(int i=6;i<51;i++){
            chart[i]=0xff000000;
            int a=chart[LabSheet.left[i]],b=chart[LabSheet.right[i]],t=LabSheet.amount[i];
            for(int k=0;k<24;k+=8)chart[i]|=(((a>>k&255)*(4-t)+(b>>k&255)*t+2)/4)<<k;
        }
        chart[43]+=18<<16;
        Panel measured=OpenInk.tables(chart)[id];
        int changes=0;
        for(int c=0;c<0xffffff;c+=10007)if(measured.mapped(c)!=p.mapped(c))changes++;
        assert changes>0;
        assert OpenInk.tables(null)[id].mapped(0xff9940ca)==violet;
        RasterMemo cache=new RasterMemo(4);
        Map<String,Integer> key=new HashMap<>();
        key.put("Color",1);
        assert cache.find(key,p)==null;
        byte[] raw={1,2};
        cache.save(key,raw);
        key.put("Color",2);
        assert cache.find(key,p)==null;
        cache.save(key,raw);
        assert cache.find(Map.of("Color",1),p)==raw;
        cache.save(Map.of("Color",3),raw);
        assert cache.find(key,p)==null;
        assert cache.find(Map.of("Color",1),measured)==null;
        System.out.println("OKLab, neutral axis, hue ordering, camera mixtures and bounded cache passed");
    }
}
