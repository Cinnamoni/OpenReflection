// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;
class LocalCheck {
    public static void main(String[] args){
        Map<String,Integer> settings=new HashMap<>();
        settings.put("@count",2);settings.put("@x0",300);settings.put("@x1",900);
        settings.put("@y0",800);settings.put("@y1",800);settings.put("@radius",100);
        settings.put("@brightness",30);settings.put("@feather",100);
        for(int w:new int[]{120,300,600,1200}){
            int[] p=new int[w*w*4/3];
            int mid=w*2/3*w+w/2;
            for(int mode=0;mode<3;mode++){
                Arrays.fill(p,0xff606060);
                settings.put("@tool",mode);
                new LocalEdits(settings).apply(p,w);
                assert Quality.luma(p[mid])>100;
                assert Quality.luma(p[mid+w/2-1])==96;
                if(mode==0)assert Quality.luma(p[mid-w/4*w])==96;
                if(mode==1)assert Quality.luma(p[mid-w/3])==126;
            }
            Arrays.fill(p,0xffbbbbbb);
            p[mid]=0xff000000;
            int[] before=p.clone();
            LocalEdits.simulate(p,w,0,0);
            assert Arrays.equals(p,before);
            LocalEdits.simulate(p,w,1,3);
            assert (p[0]&255)<(p[0]>>16&255);
            if(w>=300)assert p[mid]!=0xff000000;
        }
        System.out.println("Brush, linear and radial masks and display-only lighting passed");
    }
}
