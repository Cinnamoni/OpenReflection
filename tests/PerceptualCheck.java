// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

// Proof ranking still uses perceptual colour distance independently of dithering.
class PerceptualCheck {
    public static void main(String[] args){
        for(int a:Photo.palette)for(int b:Photo.palette){
            double[] x=Colour.lab(a),y=Colour.lab(b);
            double d=Perceptual.distance(x,y);
            assert Double.isFinite(d)&&d>=0;
            assert (d==0)==(a==b);
            assert d==Perceptual.distance(y,x);
        }
    }
}
