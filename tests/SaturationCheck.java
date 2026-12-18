// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

class SaturationCheck {
    static double saturation(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,hi=Math.max(r,Math.max(g,b));
        return hi==0?0:(hi-Math.min(r,Math.min(g,b)))/(double)hi;
    }
    public static void main(String[] args){
        Panel[] base=OpenInk.tables(null);
        // Synthetic reference with deliberately muted and boosted regions.
        int n=1<<18;
        byte[] bytes=new byte[50+4*n];
        for(int i=0;i<n;i++){
            int r=(i>>12)*255/63,g=(i>>6&63)*255/63,b=(i&63)*255/63;
            int ref=Render.adjust(Ultra.rgb(r,g,b),r>g?75:145,100,0);
            for(int j=0;j<3;j++)bytes[50+3*i+j]=(byte)(ref>>(16-8*j));
        }
        Panel reference=Panel.fromEI41(bytes);
        Panel[] tuned=OpenInk.tables(null,reference);
        assert tuned.length==base.length&&tuned.length==15;
        assert OpenInk.tables(null,reference)[0]==tuned[0];
        for(int t=0;t<tuned.length;t++){
            double before=0,after=0;
            int up=0,down=0;
            for(int i=0;i<n;i++){
                int c=Ultra.rgb((i>>12)*4,(i>>6&63)*4,(i&63)*4);
                int a=base[t].mapped(c),b=tuned[t].mapped(c);
                double target=saturation(reference.mapped(c));
                double old=Math.abs(saturation(a)-target),next=Math.abs(saturation(b)-target);
                assert next<=old;
                assert Math.abs(Quality.luma(a)-Quality.luma(b))<=1;
                assert tuned[t].choose(i)==base[t].choose(i);
                if(Cartoon.spread(i>>12,i>>6&63,i&63)<=2)assert a==b;
                before+=old;after+=next;
                if(saturation(b)>saturation(a))up++;
                if(saturation(b)<saturation(a))down++;
            }
            for(int ink=0;ink<6;ink++)for(int k=0;k<3;k++)
                assert base[t].component(ink,k)==tuned[t].component(ink,k);
            assert up>0&&down>0&&after<before*.85;
            System.out.printf("%s: saturation gap %.4f -> %.4f%n",SpectraLooks.labels()[t],before/n,after/n);
        }
        Panel[] fallback=OpenInk.tables(null);
        for(int t=0;t<base.length;t++)for(int i=0;i<n;i++){
            int c=Ultra.rgb((i>>12)*4,(i>>6&63)*4,(i&63)*4);
            assert fallback[t].mapped(c)==base[t].mapped(c);
        }
    }
}
