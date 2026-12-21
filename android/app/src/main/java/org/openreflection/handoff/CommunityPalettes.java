// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Local lookup grids in Photo order. Neither source supplies a panel transfer curve. */
final class CommunityPalettes {
    static final String PAINTER_NAME="PhotoPainter";
    static final String ESP32_NAME="ESP32 Spectra E6";

    // Active palette and distance specification (not the commented experiment):
    // https://github.com/Toon-nooT/PhotoPainter-E-Ink-Spectra-6-image-converter/blob/74a575d3871230ab7981992ade5fc3a035bf79ef/ConvertTo6ColorsForEInkSpectra6.py
    private static final class Painter {
        static final Panel TABLE=build(new int[]{
            0x000000,0xffffff,0xffff00,0xff0000,0x0000ff,0x00ff00},true);
    }
    static Panel painter(){return Painter.TABLE;}

    // BMP indices 0..5. The firmware delegates quantization to a remote service.
    // https://github.com/shi-314/esp32-spectra-e6/blob/af7e08ada41b7fa9c76ee35fa8b05418d8475b27/src/ImageScreen.cpp
    private static final class Esp32 {
        static final Panel TABLE=build(new int[]{
            0x000000,0xffffff,0xe6e600,0xcc0000,0x0033cc,0x00cc00},false);
    }
    static Panel esp32(){return Esp32.TABLE;}

    private static int distance(int r,int g,int b,boolean painter){
        if(!painter)return r*r+g*g+b*b;
        // PhotoPainter uses weights (5,7,8)/20, RGB factor 1.125 and
        // squared luma factor .60. Scale by 4000/3 to compare as integers.
        int luma=5*r+7*g+8*b;
        return 75*(5*r*r+7*g*g+8*b*b)+2*luma*luma;
    }

    private static Panel build(int[] inks,boolean painter){
        int size=64*64*64;
        byte[] data=new byte[18+4*size];
        for(int i=0;i<18;i++)data[i]=(byte)(inks[i/3]>>(16-8*(i%3)));
        for(int i=0;i<size;i++){
            int r=i>>12,g=i>>6&63,b=i&63;
            // Identity targets use interpolation nodes. Selectors use the
            // centre of each 4-code bin because Panel.index drops two bits.
            int pos=18+3*i;
            data[pos]=(byte)(r*255/63);
            data[pos+1]=(byte)(g*255/63);
            data[pos+2]=(byte)(b*255/63);
            int best=Integer.MAX_VALUE;
            for(int j=0;j<inks.length;j++){
                int c=inks[j];
                int score=distance(8*r+3-2*(c>>16),8*g+3-2*(c>>8&255),
                                   8*b+3-2*(c&255),painter);
                if(score<best){
                    best=score;
                    data[18+3*size+i]=(byte)j;
                }
            }
        }
        return Panel.identityGrid(data);
    }
}
