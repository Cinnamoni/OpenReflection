package org.openreflection.handoff;

final class Perceptual {
    static double distance(double[] a,double[] b){
        double l=a[0]-b[0],u=a[1]-b[1],v=a[2]-b[2];
        // Cross product emphasises hue errors in saturated mixtures.
        double hue=a[1]*b[2]-a[2]*b[1];
        return l*l+1.35*(u*u+v*v)+6*hue*hue;
    }
}
