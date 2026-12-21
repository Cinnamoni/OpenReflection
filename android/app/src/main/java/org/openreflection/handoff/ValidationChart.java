// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.*;

/** Independent 45 recipes (unequal pairs and four-ink mixtures), never fitted. */
final class ValidationChart {
    static final int[][] RECIPES=new int[51][6];
    private static final int[] NEUTRAL={8,8,0,0,0,0};
    static {
        for(int i=0;i<6;i++)RECIPES[i][i]=16;
        int n=6;
        for(int a=0;a<6;a++)for(int b=a+1;b<6;b++)for(int q:new int[]{1,7}){
            RECIPES[n][a]=16-q;RECIPES[n++][b]=q;
        }
        for(int a=0;a<6;a++)for(int b=a+1;b<6;b++){
            Arrays.fill(RECIPES[n],4);RECIPES[n][a]=RECIPES[n][b]=0;n++;
        }
        if(n!=51)throw new AssertionError();
    }
    static int[] recipe(int cell){
        if(cell==CalibrationSheet.NEUTRAL)return NEUTRAL;
        return RECIPES[CalibrationSheet.CELLS[2][cell]];
    }
    static int pigment(int cell,int rank){
        int[] r=recipe(cell);int sum=0;
        for(int i=0;i<6;i++)if(rank<(sum+=256*r[i]))return i;
        throw new AssertionError();
    }
    static double reference(int cell,int[] colors,int shift,boolean linear){
        int[] r=recipe(cell);double sum=0;
        for(int i=0;i<6;i++){int c=Ultra.ch(colors[i],shift);sum+=r[i]*(linear?CalibrationSheet.LINEAR[c]:c)/16.;}
        return sum;
    }
    static Map<String,Object> report(int[] validation,PigmentModel model){
        if(validation.length!=51||model==null)throw new IllegalArgumentException("Incomplete validation");
        PigmentModel observed=new PigmentModel(Arrays.copyOf(validation,6));
        double mean=0,max=0,light=0,hue=0,neutral=0;int worst=0,neutrals=0;
        double[] errors=new double[45];
        int[] actual=new int[45],predicted=new int[45];
        for(int i=6;i<51;i++){
            int a=observed.relativeColour(validation[i]),b=model.relative(RECIPES[i]);
            double[] x=lab(a),y=lab(b);
            double e=deltaE(x,y);errors[i-6]=e;actual[i-6]=a;predicted[i-6]=b;
            mean+=e;if(e>max){max=e;worst=i-5;}
            light+=Math.abs(x[0]-y[0]);
            double da=x[1]-y[1],db=x[2]-y[2],dc=Math.hypot(x[1],x[2])-Math.hypot(y[1],y[2]);
            hue+=Math.sqrt(Math.max(0,da*da+db*db-dc*dc));
            if(RECIPES[i][0]+RECIPES[i][1]==16){neutral+=e;neutrals++;}
        }
        Map<String,Object> out=new LinkedHashMap<>();
        out.put("mean",mean/45);out.put("max",max);out.put("worst",worst);
        out.put("lightness",light/45);out.put("hue",hue/45);out.put("neutral",neutral/Math.max(1,neutrals));
        out.put("errors",errors);out.put("observed",actual);out.put("predicted",predicted);return out;
    }
    // D65 CIELAB after camera black/white normalization. Relative error,
    // not a substitute for spectrophotometer or a camera ICC profile.
    static double[] lab(int c){
        double r=CalibrationSheet.LINEAR[Ultra.ch(c,16)],g=CalibrationSheet.LINEAR[Ultra.ch(c,8)],b=CalibrationSheet.LINEAR[Ultra.ch(c,0)];
        double x=f((.4124564*r+.3575761*g+.1804375*b)/.95047),y=f(.2126729*r+.7151522*g+.0721750*b),z=f((.0193339*r+.1191920*g+.9503041*b)/1.08883);
        return new double[]{116*y-16,500*(x-y),200*(y-z)};
    }
    private static double f(double t){return t>216./24389?Math.cbrt(t):(24389./27*t+16)/116;}
    private static double angle(double b,double a){double h=Math.toDegrees(Math.atan2(b,a));return h<0?h+360:h;}
    private static double cos(double a){return Math.cos(Math.toRadians(a));}
    private static double sin(double a){return Math.sin(Math.toRadians(a));}
    private static double sq(double a){return a*a;}
    static double deltaE(double[] x,double[] y){
        double c1=Math.hypot(x[1],x[2]),c2=Math.hypot(y[1],y[2]),c=(c1+c2)/2;
        double g=.5*(1-Math.sqrt(Math.pow(c,7)/(Math.pow(c,7)+Math.pow(25,7))));
        double a1=(1+g)*x[1],a2=(1+g)*y[1],p1=Math.hypot(a1,x[2]),p2=Math.hypot(a2,y[2]);
        double h1=angle(x[2],a1),h2=angle(y[2],a2),dh=h2-h1;
        if(p1*p2==0)dh=0;else if(dh>180)dh-=360;else if(dh<-180)dh+=360;
        double h=p1*p2==0?h1+h2:Math.abs(h1-h2)<=180?(h1+h2)/2:h1+h2<360?(h1+h2+360)/2:(h1+h2-360)/2;
        double l=(x[0]+y[0])/2,p=(p1+p2)/2;
        double t=1-.17*cos(h-30)+.24*cos(2*h)+.32*cos(3*h+6)-.20*cos(4*h-63);
        double sl=1+.015*sq(l-50)/Math.sqrt(20+sq(l-50)),sc=1+.045*p,sh=1+.015*p*t;
        double rt=-2*Math.sqrt(Math.pow(p,7)/(Math.pow(p,7)+Math.pow(25,7)))*sin(60*Math.exp(-sq((h-275)/25)));
        double dl=(y[0]-x[0])/sl,dc=(p2-p1)/sc,dH=2*Math.sqrt(p1*p2)*sin(dh/2)/sh;
        return Math.sqrt(Math.max(0,dl*dl+dc*dc+dH*dH+rt*dc*dH));
    }
}
