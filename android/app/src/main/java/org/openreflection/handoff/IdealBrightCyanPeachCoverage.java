// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** High-key cyan, violet and peach artwork: use a source-hue six-ink
 * coverage solver with a bounded pink chroma target. The second trial
 * suppresses opposing green in blue-dominant material only when the
 * ordinary mixture cannot pass all the parent quality safeguards. */
final class IdealBrightCyanPeachCoverage{
 private IdealBrightCyanPeachCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=45*n&&100L*s.blue>=25*n&&100L*s.cyan>=15*n&&100L*s.dark<=10*n
    &&100L*s.red>=8*n&&100L*s.violet>=3*n&&100L*s.muted<=65*n&&100L*s.rose>=8*n;
 }
 static float r(float x){return IdealCyanMaterial.ramp(x);}
 static byte[] render(int[]p,float coldSat,float pinkSat,float warmSat,float shift,float guard,float jitter,float greenGuard){
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*6],next=new float[row.length],error=new float[6],direct=new float[6],memo=new float[16384*6];int[]keys=new int[16384];boolean[]valid=new boolean[16384];int[]co={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,c=p[i],z=(x+1)*6,s=c*0x9e3779b9>>>18,o=s*6;
 if(!valid[s]||keys[s]!=c){
 valid[s]=true;keys[s]=c;int l=Quality.luma(c),cr=c>>16&255,g=c>>8&255,b=c&255;
 float cool=r((b-cr-5)/22f)*r((g-cr+2)/12f)*r((l-55)/30f)*r((246-l)/26f);
 float pink=r((cr-g-5)/13f)*r((b-g+8)/12f)*r((cr-b+18)/25f)*r((l-85)/40f)*r((248-l)/24f);
 float warm=r((cr-g-8)/20f)*r((g-b-3)/20f)*r((l-85)/35f)*r((245-l)/28f);
 float sat=.75f+(coldSat-.75f)*cool+(pinkSat-.75f)*pink+(warmSat-.75f)*warm;
 IdealMixedInk.weights(c,shift,sat,.35f,72,16,memo,o,direct);
 float neutral=r((18-Cartoon.spread(cr,g,b))/12f);float blue=r((b-cr-2)/13f)*r((b-g-2)/14f);float ca=r((g-cr-5)/18f)*r((b-cr-5)/18f);
 // A cyan or violet ray need not borrow yellow/red from opposing ink.
 float rem=memo[o+2]*guard*Math.max(cool,pink);memo[o+2]-=rem;memo[o+1]+=rem*r((l-110)/60f);memo[o+4]+=rem*(1-r((l-110)/60f))*cool;memo[o]+=rem*(1-r((l-110)/60f))*(1-cool);
 // Near-neutral paper and pink skin do not acquire new green specks.
 rem=memo[o+5]*guard*Math.max(neutral,pink);memo[o+5]-=rem;float t=r((l-105)/85f);memo[o+1]+=rem*t;memo[o+4]+=rem*(1-t)*blue;memo[o]+=rem*(1-t)*(1-blue);
 float blueDominant=r((b-cr-7)/5f)*r((b-g-1)/5f);
 float lowCool=r((108-l)/20f)*r((b-cr+4)/6f)*r((g-cr+6)/6f);
 float gm=greenGuard*Math.max(blueDominant,Math.max(lowCool,neutral));
 rem=memo[o+5]*gm;memo[o+5]-=rem;
 float whitePart=.075f*r((l-95)/35f);
 float bluePart=(1-whitePart)*Math.max(cool,blue)*(1-neutral);
 memo[o+1]+=rem*whitePart;memo[o+4]+=rem*bluePart;memo[o]+=rem*(1-whitePart-bluePart);
 if(l<64){memo[o]+=memo[o+1];memo[o+1]=0;}
 float total=0;for(int k=0;k<6;k++)total+=memo[o+k];if(total>0)for(int k=0;k<6;k++)memo[o+k]/=total;
 }
 float tr=0;for(int k=0;k<6;k++){float f=memo[o+k],v=row[z+k];if(f<=.00001f){tr+=v;v=0;}error[k]=f+v;}
 int anchor=memo[o+1]>memo[o]?1:0;error[anchor]+=tr;float best=-Float.MAX_VALUE;int ink=anchor;for(int k=0;k<6;k++)if(memo[o+k]>.00001f){float v=error[k]+jitter*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);if(v>best){best=v;ink=k;}}
 error[ink]-=1;raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
 for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float f=co[j+2]/4f;float[]d=dy==0?row:next;for(int k=0;k<6;k++)d[z+dx*6+k]+=error[k]*f;}
 }float[]t=row;row=next;next=t;Arrays.fill(next,0);}
 return raw;
 }

 static boolean improved(int[]source,byte[]base,byte[]candidate){
  if(Arrays.equals(base,candidate))return false;
  IdealProofContext proof=new IdealProofContext(source,base,candidate);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof))return false;
  if(IdealNightFloor.rejection(source,base,candidate)!=null||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null)return false;
  int w=FrameTools.width(source),h=source.length/w,b=IdealLuminousGlass.glints(source,base,w,h),a=IdealLuminousGlass.glints(source,candidate,w,h);
  return b-a<=Math.max(10,100*source.length/1920000f)+.015f*b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels);
  byte[]candidate=render(source,.9f,1.3f,1.1f,4,.8f,.045f,0);
  if(!improved(source,base,candidate)){
   candidate=render(source,.9f,1.2f,1.1f,4,.8f,.045f,1);
   if(!improved(source,base,candidate))return base;
  }
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
