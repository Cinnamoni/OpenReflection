// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

class VisionCheck {
    public static void main(String[] args){
        int[] codes={0,1,2,3,5,6};
        for(int i=0;i<6;i++)for(int j=0;j<6;j++){
            byte[] packed={(byte)(codes[i]*16+codes[j])};
            assert Vision.ink(packed,0)==i;
            assert Vision.ink(packed,1)==j;
        }
    }
}
