// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.io.*;
final class ContinuousV3Mode {
 static final int MODE=106;
 private static volatile AdaptiveRegional6D engine;
 static synchronized void load(InputStream input) throws IOException {
  try(InputStream in=input){if(engine==null)engine=new AdaptiveRegional6D(new ContinuousV3Sparse(in));}
 }
 static boolean ready(){return engine!=null;}
 static byte[] raster(int[] pixels,int width,int height){
  if((width&1)!=0)throw new IllegalArgumentException("Packed raster requires even width");
  AdaptiveRegional6D e=engine;if(e==null)throw new IllegalStateException("Paperlesspaper V3 calibration unavailable");
  byte[] codes=e.render(pixels,width,height),packed=new byte[codes.length/2];
  for(int i=0;i<codes.length;i++){int code=codes[i]&255;int k=0;while(k<Photo.codes.length&&Photo.codes[k]!=code)k++;
   if(k==Photo.codes.length)throw new IllegalStateException("Invalid pigment");
   pixels[i]=Photo.palette[k];packed[i/2]|=(byte)(code<<((i&1)==0?4:0));}
  return packed;
 }
}
