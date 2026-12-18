// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;
import java.util.Random;

class WireCheck {
    private int pos;
    private int take(byte[] stream, int width) {
        int n = 0;
        while (width-- > 0) {
            assert pos < 8 * (stream.length - 2);
            n = 2 * n + ((stream[pos / 8] >>> (7 - pos % 8)) & 1);
            pos++;
        }
        return n;
    }

    private void verify(byte[] input) {
        byte[] encoded = new Photo().encode(input);
        byte[] output = new byte[input.length];
        pos = 0;
        int end = 0;
        while (end < output.length) {
            if (take(encoded, 1) == 1) output[end++] = (byte)take(encoded, 8);
            else {
                int back = take(encoded, 11) + 1;
                int count = take(encoded, 4) + 1;
                assert back <= end;
                while (count-- > 0) {
                    output[end] = output[end - back];
                    end++;
                }
            }
        }
        assert Arrays.equals(input, output);
        assert (pos + 7) / 8 == encoded.length - 2;
        while (pos % 8 != 0) assert take(encoded, 1) == 0;
        int check = 0;
        for (byte v : output) {
            check ^= v & 255;
            for (int i=0; i<8; i++) check = (check >>> 1) ^ ((check & 1) != 0 ? 0x8408 : 0);
        }
        assert (encoded[encoded.length - 2] & 255) == check >>> 8;
        assert (encoded[encoded.length - 1] & 255) == (check & 255);
    }
    public static void main(String[] args) {
        Random r = new Random(98);
        WireCheck test = new WireCheck();
        for (int n : new int[]{0,1,2,3,16,127,128,255,256,2048,60000,60001,960000}) {
            byte[] data = new byte[n];
            test.verify(data);
            r.nextBytes(data);
            test.verify(data);
            for (int i=0;i<n;i++) data[i]=(byte)(i%13);
            test.verify(data);
        }
        for (byte[] bad : new byte[][]{
            {10,6,8,3,40,1,40,0}, {10,6,8,3,40,0,72,2},
            {10,6,8,3,40,0,74,0}, {10,4,8,3,40,0,10,0}}) {
            assert !Info.eligible(bad,0,bad.length);
        }
        System.out.println("Round trips and ambiguous access records passed");
    }
}
