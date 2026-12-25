// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class WarmBuiltMaterialCheck {
    private static void require(boolean pass,String message){if(!pass)throw new AssertionError(message);}
    private static int[] fixture(int w,boolean flat,boolean cool,boolean deep){
        int h=w*4/3,step=Math.max(1,Math.round(w*4/1200f));int[] p=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int k=flat?5:((x/step+3*(y/step))%10);
            int c=k<3?0xff502d23:k<5?0xff794930:k<8?0xffad7949:0xff8e8278;
            if(cool)c=Ultra.rgb(c&255,c>>8&255,c>>16&255);
            if(deep)c=Ultra.rgb((c>>16&255)/4,(c>>8&255)/4,(c&255)/4);
            p[y*w+x]=c;
        }
        return p;
    }
    public static void main(String[]args){
        Panel ideal=Skipper.ideal();
        for(int w:new int[]{120,300,600,1200}){
            int h=w*4/3;
            int[] positive=fixture(w,false,false,false);
            require(IdealShadow.acceptsWarmBuiltMaterial(positive,w,h),"textured warm material at "+w);
            require(!IdealShadow.acceptsWarmBuiltMaterial(fixture(w,true,false,false),w,h),"flat warm fields stay on parent");
            require(!IdealShadow.acceptsWarmBuiltMaterial(fixture(w,false,true,false),w,h),"cool textures stay on parent");
            require(!IdealShadow.acceptsWarmBuiltMaterial(fixture(w,false,false,true),w,h),"deep low-key image stays on parent");
            byte[] selected=IdealShadow.raster(positive.clone(),ideal,true,1,false);
            byte[] mixed=IdealShadow.raster(positive.clone(),ideal,true,5,false);
            require(Arrays.equals(selected,mixed),"warm texture uses exact existing mixed transport");
            for(int i=0;i<positive.length;i++)if(Quality.luma(positive[i])<64)
                require(Vision.ink(selected,i)!=1,"deep warm material must not use white ink");
        }
        System.out.println("Warm material texture, positive/negative palettes, mixed-route selection and deep-white protection checked.");
    }
}
