// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

class RegionalRampCheck {
    public static void main(String[] args){
        int[] shades={0x40186a,0x15435d,0x753045,0x996adc};
        if(args.length==1&&args[0].equals("--list")){
            for(int shade:shades)System.out.printf("shade%06x%n",shade);
            return;
        }
        if(args.length>1)throw new IllegalArgumentException("Expected one shade group");
        boolean matched=false;
        for(int shade:shades){
            if(args.length==1&&!args[0].equals(String.format("shade%06x",shade)))continue;
            matched=true;
            int w=1200;
            int[] p=new int[w*1600];
            // The source is constant across each row. Compute the exact
            // reference colour once before the renderer mutates the pixels.
            int[] mappedByRow=new int[1600];
            for(int y=0;y<1600;y++){
                int t=y*99/1599;
                int source=Ultra.rgb((shade>>16)+t,(shade>>8&255)+t,(shade&255)+t);
                java.util.Arrays.fill(p,y*w,(y+1)*w,source);
                mappedByRow[y]=SpectraRange.map(source);
            }
            byte[] raw=Regional.raster(p,100,85,false);
            int white=0,isolated=0;
            double energy=0;
            for(int i=0;i<p.length;i++){
                assert Photo.palette[Vision.ink(raw,i)]==p[i];
                if(p[i]==-1){
                    white++;
                    if(i>w&&i<p.length-w&&p[i-1]!=-1&&p[i+1]!=-1&&p[i-w]!=-1&&p[i+w]!=-1)isolated++;
                }
                int d=Quality.luma(p[i])-Quality.luma(mappedByRow[i/w]);
                energy+=d*d;
            }
            int worst=0;
            for(int y=0;y<1600;y+=16)for(int shift=0;shift<24;shift+=8){
                int delta=0;
                for(int i=y*w;i<(y+16)*w;i++)
                    delta+=((p[i]>>shift)&255)-((mappedByRow[i/w]>>shift)&255);
                worst=Math.max(worst,Math.abs(delta));
            }
            // Pre-change isolated counts: 457422 violet, 433714 teal,
            // 525130 rose. Pale violet needs white to retain its value.
            assert worst<4*16*w;
            if(shade==0x40186a)assert isolated<210000&&white<260000;
            if(shade==0x15435d)assert isolated<255000&&white<310000;
            if(shade==0x753045)assert isolated<375000&&white<490000;
            if(shade==0x996adc)assert white>1150000&&white<1190000;
            System.out.printf("%06x white=%d isolated=%d RMS=%.2f max bias=%.2f%n",
                shade,white,isolated,Math.sqrt(energy/p.length),worst/(16.0*w));
        }
        if(!matched)throw new IllegalArgumentException("Unknown shade group "+args[0]);
    }
}
