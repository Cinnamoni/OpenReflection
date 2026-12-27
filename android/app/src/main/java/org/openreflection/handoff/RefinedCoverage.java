// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.DataInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.util.Arrays;

/** Experimental source-referred pigment coverage table for Skipper Refined.
 * The existing EI41 LUT remains the portable three-coordinate fallback.
 * Only the Refined profile selects this six-channel transport. */
final class RefinedCoverage {
    private RefinedCoverage() {}
    private static final int N = 64, INKS = 6, SIZE = N*N*N*INKS;
    private static final int[] COMPACT = {1,0,2, -1,1,1, 0,1,1};
    private static final class Table {
        static final byte[] DATA = load();
        private static byte[] load() {
            try (InputStream in = RefinedCoverage.class.getResourceAsStream("refined-coverage.bin")) {
                if (in == null) throw new IOException("Missing Refined coverage table");
                byte[] data = new byte[SIZE];
                new DataInputStream(in).readFully(data);
                if (in.read() != -1) throw new IOException("Invalid Refined coverage length");
                for (int p = 0; p < data.length; p += INKS) {
                    int sum = 0;
                    for (int k = 0; k < INKS; k++) sum += data[p+k] & 255;
                    if (sum != 255) throw new IOException("Invalid Refined coverage sum");
                    // EI41 file order is green before blue; Photo order is blue before green.
                    byte t = data[p+4]; data[p+4] = data[p+5]; data[p+5] = t;
                }
                return data;
            } catch (IOException e) {
                throw new IllegalStateException("Cannot load Refined coverage", e);
            }
        }
    }
    private static final int[] LO = new int[256], XL = new int[256],
        XH = new int[256], WIDTH = new int[256];
    static {
        for (int c = 0; c < 256; c++) {
            int i = Math.min(N-2, ((c+1)*(N-1)-1)/255);
            int lo = i*255/(N-1), hi = (i+1)*255/(N-1);
            LO[c] = i; XL[c] = hi-c; XH[c] = c-lo; WIDTH[c] = hi-lo;
        }
    }
    private static float neutralWhite(byte[] data, int y) {
        int i = LO[y], p = (i*(N*N+N+1))*INKS;
        return ((data[p+1]&255)*XL[y] +
            (data[p+(N*N+N+1)*INKS+1]&255)*XH[y])/(255f*WIDTH[y]);
    }
    /** Interpolate byte-normalized coverage in the original RGB grid.
     * Denominator is at most 125*255; integer sums remain exact. */
    static void weights(int c, float[] out, int off) {
        int r = c>>16&255, g = c>>8&255, b = c&255;
        byte[] data = Table.DATA;
        if (r == g && g == b) {
            // A diagonal-only sample keeps neutral source exactly achromatic.
            float f = neutralWhite(data, r);
            Arrays.fill(out, off, off+INKS, 0f);
            out[off] = 1f-f; out[off+1] = f;
            return;
        }
        int p = (LO[r]*N*N + LO[g]*N + LO[b])*INKS;
        int s00=XL[r]*XL[g], s01=XL[r]*XH[g], s10=XH[r]*XL[g], s11=XH[r]*XH[g];
        int b0=XL[b], b1=XH[b], u=N*INKS, v=N*N*INKS;
        float scale = 1f/(255f*WIDTH[r]*WIDTH[g]*WIDTH[b]);
        for (int k = 0; k < INKS; k++) {
            int q=p+k;
            int sum=s00*((data[q]&255)*b0+(data[q+INKS]&255)*b1)
                   +s01*((data[q+u]&255)*b0+(data[q+u+INKS]&255)*b1)
                   +s10*((data[q+v]&255)*b0+(data[q+v+INKS]&255)*b1)
                   +s11*((data[q+v+u]&255)*b0+(data[q+v+u+INKS]&255)*b1);
            out[off+k]=sum*scale;
        }
        // Deep chromatic shadows still prohibit paper-white specks. Very
        // near-neutral shadows may use only their small LUT-defined neutral
        // budget, smoothly fading to zero by a spread of twelve RGB codes.
        int luma=Quality.luma(c);
        if (luma<=64) {
            int spread=Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b));
            float limit=0f;
            if (spread<12) {
                float t=(12-spread)/12f;
                limit=neutralWhite(data,luma)*t*t*(3f-2f*t);
            }
            float white=Math.min(out[off+1],limit);
            out[off]+=out[off+1]-white;
            out[off+1]=white;
        }
    }
    static byte[] raster(int[] p) { return raster(p, true); }
    static byte[] raster(int[] p, boolean compact) {
        int w = FrameTools.width(p), h = p.length/w;
        byte[] raw = new byte[p.length/2];
        float[] row = new float[(w+2)*INKS], next = new float[row.length],
            error = new float[INKS], memo = new float[16384*INKS];
        int[] keys = new int[16384]; boolean[] valid = new boolean[keys.length];
        int[] taps = compact ? COMPACT : Render.kernels[0];
        float div = compact ? 4f : 16f;
        for (int y = 0; y < h; y++) {
            FrameTools.checkpoint(y);
            int dir = (y&1)==0 ? 1 : -1;
            for (int x = dir==1 ? 0 : w-1; x >= 0 && x < w; x += dir) {
                int i=y*w+x, c=p[i]&0xffffff, z=(x+1)*INKS;
                int slot=(c*0x9e3779b9)>>>18, off=slot*INKS;
                if (!valid[slot] || keys[slot]!=c) {
                    valid[slot]=true; keys[slot]=c; weights(c,memo,off);
                }
                float transfer=0f;
                for (int k=0;k<INKS;k++) {
                    float f=memo[off+k], res=row[z+k];
                    if (f<=0.00001f) { transfer+=res; res=0f; }
                    error[k]=f+res;
                }
                // Assign displaced residual only to a pigment allowed at this pixel.
                int anchor=0;
                for (int k=1;k<INKS;k++) if (memo[off+k]>memo[off+anchor]) anchor=k;
                error[anchor]+=transfer;
                int ink=anchor; float best=-Float.MAX_VALUE;
                for (int k=0;k<INKS;k++) if (memo[off+k]>0.00001f && error[k]>best) {
                    best=error[k]; ink=k;
                }
                error[ink]-=1f;
                for (int j=0;j<taps.length;j+=3) {
                    int dx=dir*taps[j],dy=taps[j+1];
                    if (x+dx<0||x+dx>=w||y+dy>=h) continue;
                    float f=taps[j+2]/div; float[] d=dy==0?row:next;
                    for (int k=0;k<INKS;k++) d[z+dx*INKS+k]+=error[k]*f;
                }
                raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
            }
            float[] t=row; row=next; next=t; Arrays.fill(next,0f);
        }
        for (int i=0;i<p.length;i++) p[i]=Photo.palette[Vision.ink(raw,i)];
        return raw;
    }
}
