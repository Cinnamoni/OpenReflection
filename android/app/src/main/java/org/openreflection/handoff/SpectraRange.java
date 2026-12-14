package org.openreflection.handoff;

// Nominal RGB hull of K,W,Y,R,B,G. Work on the result of any selected LUT.
final class SpectraRange {
 static boolean applies(int m){
  return m>=0&&m<=4||m==Colour.LAB||m==ExtraDither.GRADIENT||m==PrintDither.APPROX;
 }
 static boolean neutral(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255;
  int lo=Math.min(r,Math.min(g,b)),hi=Math.max(r,Math.max(g,b));
  return hi-lo<=(hi<40||lo>215?10:6);
 }
 static int map(int c){
  if(neutral(c))return 0xff000000|Quality.luma(c)*0x010101;
  int r=c>>16&255,g=c>>8&255,b=c&255;
  int delta=Math.abs(r-g);
  if(delta+b<=255)return c;
  // Hold the neutral floor fixed and preserve the ratio of the two chromatic inks.
  int white=Math.min(r,g),sum=delta+b-white;
  int primary=(delta*(255-white)+sum/2)/sum;
  return Ultra.rgb(white+(r>g?primary:0),white+(g>r?primary:0),255-primary);
 }
 // Constrain output using the undisturbed target. Project incoming residuals
 // onto the grey axis, preventing chromatic errors from leaking past neutrals.
 static int constrain(int c,int[] rgb,int winner){
  int r=c>>16&255,g=c>>8&255,b=c&255;
  if(r==g&&g==b){
   int y=r==0||r==255?r:(54*rgb[0]+183*rgb[1]+19*rgb[2]+128)>>8;
   rgb[0]=rgb[1]=rgb[2]=y;
   return y>=128?1:0;
  }
  if(Math.min(r,g)==0&&b+Math.max(r,g)==255&&b>0&&b<255)
   return rgb[2]>rgb[r>g?0:1]?4:r>g?3:5;
  return winner;
 }
}
