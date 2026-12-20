// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.ArrayList;
import java.util.List;

/** Project Standard targets onto the union of the six inks' three-ink
 * triangles. Coordinates are renderer RGB coverage, not measured light.
 * The camera correction, when present, has already been applied.
 */
final class Balanced {
    // Weighted RGB error plus a brightness penalty. The same inner product
    // must be used for both the projection and the final comparison.
    private static double dot(double r,double g,double b,double x,double y,double z){
        return r*x+g*y+b*z+2*(.2126*r+.7152*g+.0722*b)*(.2126*x+.7152*y+.0722*z);
    }

    private static final class Face {
        final double r,g,b,ur,ug,ub,vr,vg,vb,uu,uv,vv,det;
        Face(int a,int u,int v){
            r=a>>16&255;g=a>>8&255;b=a&255;
            ur=(u>>16&255)-r;ug=(u>>8&255)-g;ub=(u&255)-b;
            vr=(v>>16&255)-r;vg=(v>>8&255)-g;vb=(v&255)-b;
            uu=dot(ur,ug,ub,ur,ug,ub);
            uv=dot(ur,ug,ub,vr,vg,vb);
            vv=dot(vr,vg,vb,vr,vg,vb);
            det=uu*vv-uv*uv;
        }
    }

    private static final Face[] faces=build(Photo.palette);
    private static class Measured {
        static final Face[] faces=build(palette());
        static int[] palette(){
            int[] ink=new int[6];
            Panel p=Dke133.TABLE;
            for(int i=0;i<6;i++)ink[i]=Ultra.rgb(p.component(i,0),p.component(i,1),p.component(i,2));
            return ink;
        }
    }
    private static Face[] build(int[] ink){
        List<Face> all=new ArrayList<>();
        for(int i=0;i<6;i++)for(int j=i+1;j<6;j++){
            // Include every edge once, so projections outside a triangle
            // are handled by its boundaries without snapping to a corner.
            all.add(new Face(ink[i],ink[j],ink[i]));
            for(int k=j+1;k<6;k++)all.add(new Face(ink[i],ink[j],ink[k]));
        }
        return all.toArray(new Face[0]);
    }

    static int map(int c){return project(c,faces);}
    static int measured(int c){return project(c,Measured.faces);}
    private static int project(int c,Face[] faces){
        int r=c>>16&255,g=c>>8&255,b=c&255;
        if(SpectraRange.neutral(c))return 0xff000000|Quality.luma(c)*0x010101;
        double best=Double.POSITIVE_INFINITY;
        int target=c;
        for(Face f:faces){
            double x=r-f.r,y=g-f.g,z=b-f.b;
            double u=dot(x,y,z,f.ur,f.ug,f.ub),s,t;
            if(f.vv==0){
                s=Math.min(1,Math.max(0,u/f.uu));t=0;
            }else{
                double v=dot(x,y,z,f.vr,f.vg,f.vb);
                s=(u*f.vv-v*f.uv)/f.det;
                t=(v*f.uu-u*f.uv)/f.det;
                if(s<0||t<0||s+t>1)continue;
            }
            double dr=x-s*f.ur-t*f.vr,dg=y-s*f.ug-t*f.vg,db=z-s*f.ub-t*f.vb;
            double error=dot(dr,dg,db,dr,dg,db);
            if(error<best){
                if(error<1e-8)return c;
                best=error;
                target=Ultra.rgb((int)Math.round(r-dr),(int)Math.round(g-dg),(int)Math.round(b-db));
            }
        }
        return target;
    }
}
