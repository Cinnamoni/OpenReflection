package org.openreflection.handoff;

// Work in the same normalized RGB space as the Silk targets. Model the
// printable envelope by the hull of K,W,Y,R,B,G, not a measured ICC profile.
final class Vivid {
 static final int SLOT=5;
 private static final double[] H={29.23,109.77,142.50,264.05,389.23};
 private static final double[] BOOST={.08,.05,.12,.15,.08};
 static double gain(double hue){
  if(hue<H[0])hue+=360;
  for(int i=1;i<H.length;i++)if(hue<=H[i]){
   double t=(hue-H[i-1])/(H[i]-H[i-1]);
   return BOOST[i-1]+t*(BOOST[i]-BOOST[i-1]);
  }
  return BOOST[0];
 }
 static double ramp(double x){x=Math.min(1,Math.max(0,x));return x*x*(3-2*x);}
 static double cube(double v){return v*v*v;}
 static boolean convert(double l,double a,double b,double[] out){
  double u=cube(l+.3963377774*a+.2158037573*b);
  double v=cube(l-.1055613458*a-.0638541728*b);
  double w=cube(l-.0894841775*a-1.291485548*b);
  double r=4.0767416621*u-3.3077115913*v+.2309699292*w;
  double g=-1.2684380046*u+2.6097574011*v-.3413193965*w;
  double blue=-.0041960863*u-.7034186147*v+1.707614701*w;
  out[0]=r;out[1]=g;out[2]=blue;
  return Math.min(r,Math.min(g,blue))>=-1e-6&&Math.max(r,Math.max(g,blue))<=1.000001
    &&blue+Math.abs(r-g)<=1.000001;
 }
 static double neutral(double[] rgb){
  return 1-Math.max(rgb[0],Math.max(rgb[1],rgb[2]))+Math.min(rgb[0],Math.min(rgb[1],rgb[2]));
 }
 static int tune(int source,int target){
  int r=source>>16&255,g=source>>8&255,b=source&255;
  int spread=Cartoon.spread(r,g,b);
  if(spread<=10||Math.min(r,Math.min(g,b))>=235)return target;
  // Protect warm skin-like inputs and taper near whites and greys.
  double skin=r>g&&g>=b&&r-b<=120&&r>=80&&r-g<85?1:0;
  if(skin>0)return target;
  double weight=ramp((spread-10)/55.)*(1-ramp((Quality.luma(source)-214)/36.));
  double[] q=Colour.lab(target);
  double l=q[0],a=q[1],z=q[2],c=Math.sqrt(a*a+z*z);
  if(c<.012||weight<.001)return target;
  double h=Math.toDegrees(Math.atan2(z,a));if(h<0)h+=360;
  // Midpoint slope +6%, no exposure offset. Avoid pushing solid primaries
  // away from the cusp where they are already printable.
  double sat=spread/255.;
  double light=l+.06*(l-.5)*4*l*(1-l)*weight*(1-sat*sat);
  // Near a coloured ink, prefer higher chroma over dilution with black
  // or white. The extra pressure falls away between ink hues.
  double affinity=0;
  for(double anchor:H){
   double d=Math.abs(h-anchor);d=Math.min(d,Math.abs(360-d));
   affinity=Math.max(affinity,1-ramp(d/42));
  }
  double purity=.085*affinity*ramp((sat-.42)/.50)*ramp((c-.05)/.12);
  double scale=1+weight*gain(h);
  // For an ideal K/W/primary mixture, min RGB estimates white coverage
  // and 1-max RGB estimates black. Compare nearby constant-hue candidates.
  if(purity>0&&convert(light,a*scale,z*scale,q)){
   double best=neutral(q),chosen=scale;
   for(int n=1;n<=4;n++){
    double step=weight*purity*n/4;
    if(!convert(light,a*(scale+step),z*(scale+step),q))break;
    double cost=neutral(q)+2*step*step;
    if(cost<best){best=cost;chosen=scale+step;}
   }
   scale=chosen;
  }
  // Reduce only chroma along a constant OKLCH hue ray.
  if(!convert(light,a*scale,z*scale,q)){

   double lo=0,hi=scale;
   if(convert(l,a,z,q)){light=l;lo=1;}
   for(int step=0;step<12;step++){
    double mid=(lo+hi)*.5;
    if(convert(light,a*mid,z*mid,q))lo=mid;else hi=mid;
   }
   convert(light,a*lo,z*lo,q);
  }
  return Ultra.rgb(Paper.gamma(q[0]),Paper.gamma(q[1]),Paper.gamma(q[2]));
 }
}
