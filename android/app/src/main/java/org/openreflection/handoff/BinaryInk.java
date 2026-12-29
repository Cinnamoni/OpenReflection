// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Scalar perceptual luminance diffusion. The packed frame consists only of
 * paper white and one selected physical pigment; never a six-colour mixture. */
final class BinaryInk {
    private BinaryInk(){}
    // Stable selector IDs: black, red, yellow, green, blue (white is paper).
    private static final int[] INKS={0,3,2,5,4};

    static int ink(int choice){
        return INKS[choice>=0&&choice<INKS.length?choice:0];
    }

    /** Serpentine Floyd–Steinberg with source-local blue-noise threshold
     * variation. A stronger perturbation in smooth areas breaks repetitive
     * worms; true edges retain the ordinary fine diffusion. */
    static byte[] raster(int[] pixels,int choice,int strength){
        return raster(pixels,choice,strength,0,false);
    }

    /** Photo keeps the original full tonal range. Manga clears paper
     * and deepens ink without deleting mid-tone screens. Line art has a
     * narrow transition, retaining antialiased strokes without background dots.
     * Strength still controls diffusion in the transition for every preset. */
    static int tone(int luma,int preset){
        int low,high;
        switch(preset){
            case 1: low=22;high=232;break;
            case 2: low=100;high=182;break;
            default:return luma;
        }
        return Render.clip(Math.round((luma-low)*255f/(high-low)));
    }

    static byte[] raster(int[] pixels,int choice,int strength,int preset,boolean invert){
        int w=FrameTools.width(pixels),h=pixels.length/w,foreground=ink(choice);
        float scale=Math.max(0,Math.min(100,strength))/100f;
        float[] row=new float[w+4],next=new float[w+4];
        byte[] packed=new byte[pixels.length/2];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,pos=x+2,luma=Quality.luma(pixels[i]),mapped=tone(luma,preset);
                float target=mapped/255f;
                float value=Math.max(-.5f,Math.min(1.5f,target+row[pos]));
                float threshold=.5f;
                if(scale>0&&mapped!=0&&mapped!=255){
                    // The forward and lower samples have not been quantized.
                    int horizontal=x+dir>=0&&x+dir<w?
                        Math.abs(luma-Quality.luma(pixels[i+dir])):0;
                    int vertical=y+1<h?Math.abs(luma-Quality.luma(pixels[i+w])):0;
                    float flat=1f-Math.min(1f,Math.max(horizontal,vertical)/8f);
                    float variation=.08f*(.2f+.8f*flat);
                    threshold+=scale*IdealMintGrain.blueNoiseThreshold(x,y)*variation;
                }
                boolean white=mapped==255||(mapped!=0&&value>=threshold);
                // Complement the final mask, not the source or feedback.
                // Every inverse is therefore precisely the same pattern.
                int out=white!=invert?1:foreground;
                pixels[i]=Photo.palette[out];
                packed[i/2]|=(byte)(Photo.codes[out]<<((i&1)==0?4:0));
                // Pin true endpoints: no white sparks in black or tinted
                // specks in white, even adjacent to a contrasting edge.
                if(scale>0&&mapped!=0&&mapped!=255){
                    float error=(value-(white?1:0))*scale/16f;
                    if(x+dir>=0&&x+dir<w)row[pos+dir]+=error*7;
                    if(y+1<h){
                        if(x-dir>=0&&x-dir<w)next[pos-dir]+=error*3;
                        next[pos]+=error*5;
                        if(x+dir>=0&&x+dir<w)next[pos+dir]+=error;
                    }
                }
            }
            float[] prior=row;row=next;next=prior;
            Arrays.fill(prior,0);
        }
        return packed;
    }

    /** Tint the legacy Pocket black-and-white pattern without changing its
     * threshold screen or white pixels. Default black returns the same bytes. */
    static byte[] tintPocket(int[] pixels,byte[] raw,int choice){
        int pigment=ink(choice);
        if(pigment==0)return raw;
        // Never repaint a multi-colour result. Pocket itself emits 0/1.
        for(int i=0;i<pixels.length;i++){
            int id=Vision.ink(raw,i);
            if(id!=0&&id!=1)return raw;
        }
        for(int i=0;i<pixels.length;i++){
            if(Vision.ink(raw,i)==0){
                int shift=(i&1)==0?4:0;
                raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[pigment]<<shift));
                pixels[i]=Photo.palette[pigment];
            }
        }
        return raw;
    }
}
