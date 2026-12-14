package org.openreflection.handoff;

// Reference palette and method descriptions from mattcarter11/eink-dithering-tester.
// Each target has two possible error vectors but only one physical output code.
final class FullPalette {
 static final int[] reference={0x2e2c42,0xd3d6cd,0xd9c701,0xb11d19,0x316ac1,0x5c8a5b};
 static final float[][] rgb=new float[12][3], lab=new float[12][3];
 static {
  for(int i=0;i<12;i++){
   unpack(i<6?reference[i]:Photo.palette[i-6],rgb[i]);
   convert(rgb[i],lab[i]);
  }
 }
 static void unpack(int c,float[] v){v[0]=c>>16&255;v[1]=c>>8&255;v[2]=c&255;}
 static double linear(float channel){
  double u=channel/255.;
  return u<=.04045?u/12.92:Math.pow((u+.055)/1.055,2.4);
 }
 static double f(double v){return v>.008856?Math.cbrt(v):7.787037*v+4./29;}
 static void convert(float[] v,float[] out){
  double r=linear(v[0]),g=linear(v[1]),b=linear(v[2]);
  double x=f((.4124564*r+.3575761*g+.1804375*b)/.95047);
  double y=f(.2126729*r+.7151522*g+.072175*b);
  double z=f((.0193339*r+.119192*g+.9503041*b)/1.08883);
  out[0]=(float)(116*y-16);out[1]=(float)(500*(x-y));out[2]=(float)(200*(y-z));
 }
 static byte[] render(int[] p,Profile profile,Panel table,int strength){
  int w=FrameTools.width(p);
  boolean labError=profile==Profile.LAB_FULL,labMatch=profile!=Profile.RGB_FULL;
  float[][] targets=labMatch?lab:rgb,inks=labError?lab:rgb;
  float[] row=new float[3*(w+2)],next=row.clone(),v=new float[3],match=profile==Profile.HYBRID_FULL?new float[3]:v;
  byte[] result=new byte[p.length/2];
  for(int i=0;i<p.length;i++){
   int x=i%w,j=3*(x+1);
   unpack(table==null?p[i]:table.mapped(p[i]),v);
   if(labError)convert(v,v);
   for(int k=0;k<3;k++)v[k]+=row[j+k];
   if(match!=v)convert(v,match);
   int best=0;double min=Double.POSITIVE_INFINITY;
   for(int n=0;n<12;n++){
    double a=match[0]-targets[n][0],b=match[1]-targets[n][1],c=match[2]-targets[n][2];
    double d=(labMatch?2:1)*a*a+b*b+c*c;
    if(d<min){best=n;min=d;}
   }
   for(int k=0;k<3;k++){
    float e=(v[k]-inks[best][k])*strength/1600f;
    row[j+k+3]+=7*e;
    next[j+k-3]+=3*e;next[j+k]+=5*e;next[j+k+3]+=e;
   }
   int ink=best%6;
   p[i]=Photo.palette[ink];
   result[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
   if(x==w-1){float[] swap=row;row=next;next=swap;java.util.Arrays.fill(next,0);}
  }
  return result;
 }
}
