// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
final class IdealCandleWarmCoverageCheck{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[]args){for(int w:new int[]{120,300}){int h=w*4/3;int[]p=new int[w*h];byte[]b=new byte[p.length/2];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x,k=x*100/w,t=(x+y)%3;
   p[i]=k<25?Ultra.rgb(40+t,22+t,8+t):k<50?Ultra.rgb(80+t,55+t,25+t):k<75?Ultra.rgb(245+t,202+t,130+t):Ultra.rgb(190+t,140+t,75+t);
   IdealMoonlitCoverage.put(b,i,k<50?0:k<75?1:3);
  }
  check(IdealCandleWarmCoverage.accepts(IdealSamples.read(p,w,h)),"warm gate");
  int[]src=p.clone();byte[]base=b.clone(),a=IdealCandleWarmCoverage.render(p,b);
  check(Arrays.equals(src,p)&&Arrays.equals(base,b),"immutable inputs");
  check(Arrays.equals(a,IdealCandleWarmCoverage.render(p,b)),"deterministic rendering");
  byte[]phase=IdealCandleWarmCoverage.featherHighlight(p,b,a);
  for(int i=0;i<p.length;i++){int old=Vision.ink(a,i),now=Vision.ink(phase,i);
   if(old!=now)check((old==1||old==2)&&(now==1||now==2)&&Quality.luma(p[i])>=216&&Quality.luma(p[i])<238,"phase only retimes warm highlight inks");
  }
  check(!IdealCandleWarmCoverage.improved(p,b,b.clone()),"identity rejected");
  check(!IdealCandleWarmCoverage.chromatic(0xff808080),"neutral excluded");
  check(IdealCandleWarmCoverage.chromatic(0xffe0b040),"warm pigment eligible");
  int[]pix=p.clone();byte[]selected=IdealCandleWarmCoverage.select(pix,v->{for(int i=0;i<v.length;i++)v[i]=Photo.palette[Vision.ink(b,i)];return b;});
  for(int i=0;i<p.length;i++)check(pix[i]==Photo.palette[Vision.ink(selected,i)],"packed preview invariant");
  // Exercise a real warm high-luminance shoulder, with different parent
  // and candidate white/yellow phases and exact >238 glint preservation.
  byte[]lightBase=new byte[p.length/2],lightTrial=lightBase.clone();
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){int i=y*w+x;
   p[i]=Ultra.rgb(255,215+40*x/w,164+60*x/w);
   IdealMoonlitCoverage.put(lightBase,i,(x+y)%5==0?2:1);
   IdealMoonlitCoverage.put(lightTrial,i,(x+y)%5==0?1:2);
  }
  int[]lightSource=p.clone();byte[]lightBefore=lightBase.clone(),lightInput=lightTrial.clone();
  byte[]lightOut=IdealCandleWarmCoverage.featherHighlight(p,lightBase,lightTrial);
  check(!Arrays.equals(lightOut,lightTrial),"warm shoulder exercised");
  check(Arrays.equals(lightSource,p)&&Arrays.equals(lightBefore,lightBase)&&Arrays.equals(lightInput,lightTrial),"phase immutable");
  check(Arrays.equals(lightOut,IdealCandleWarmCoverage.featherHighlight(p,lightBase,lightTrial)),"phase deterministic");
  for(int i=0;i<p.length;i++){
   int old=Vision.ink(lightTrial,i),now=Vision.ink(lightOut,i),l=Quality.luma(p[i]);
   if(old!=now)check((now==1||now==2)&&l>=216&&l<238,"true glints and other tones untouched");
  }
  Arrays.fill(p,0xff606060);check(!IdealCandleWarmCoverage.accepts(IdealSamples.read(p,w,h)),"neutral gate negative");
  Arrays.fill(p,0xff4060c0);check(!IdealCandleWarmCoverage.accepts(IdealSamples.read(p,w,h)),"blue gate negative");
 }System.out.println("Candle warmth: gate, neutral hold, deterministic rendering and fallback verified.");}
}
