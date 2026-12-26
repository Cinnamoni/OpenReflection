// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Source-referred jade, gold and warm portrait pigment coverage. */
final class IdealJadePortraitCoverage{
 private IdealJadePortraitCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.green>=10*n&&100L*s.gold>=8*n&&100L*s.red>=8*n
   &&100L*s.skin>=5*n&&100L*s.blue<=15*n&&100L*s.cyan>=3*n
   &&100L*s.bright>=5*n&&100L*s.bright<=60*n&&100L*s.dark<25*n
   &&100L*s.muted>=15*n&&100L*s.muted<=70*n;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]base=parent.render(pixels);
  byte[]candidate=render(source,.4f,.3f,.25f,.9f,.8f,.2f,.35f);
  if(IdealMixedInkProof.rejection(source,base,candidate,false)!=null)return base;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static byte[] render(int[]p,float greenScale,float redScale,float whiteBoost,float sat,float darkSat,float darkGreenScale,float hard){
  return render(p,greenScale,redScale,whiteBoost,sat,darkSat,darkGreenScale,hard,false);
 }
 static byte[] render(int[]p,float greenScale,float redScale,float whiteBoost,float sat,float darkSat,float darkGreenScale,float hard,boolean warmGold){
  return render(p,greenScale,redScale,whiteBoost,sat,darkSat,darkGreenScale,hard,warmGold,false);
 }
 static byte[] renderFestiveTeal(int[]p){return render(p,.4f,.3f,.25f,.9f,.8f,.2f,.35f,false,true);}
 private static byte[] render(int[]p,float greenScale,float redScale,float whiteBoost,float sat,float darkSat,float darkGreenScale,float hard,boolean warmGold,boolean festiveTeal){
 int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],direct=new float[6],dark=new float[6];
 int[]keys=new int[16384];boolean[]valid=new boolean[keys.length];float[]memo=new float[keys.length*6];int[]co={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
 int i=y*w+x,c=p[i],l=Quality.luma(c),r=c>>16&255,g=c>>8&255,b=c&255,z=(x+1)*6,k=(c*0x9e3779b9>>>18),off=k*6;
 if(!valid[k]||keys[k]!=c){
  valid[k]=true;keys[k]=c;IdealMixedInk.weightsWarmDaylight(c,sat,memo,off,direct);
  if(l<111){float blend=1-ramp((l-96)/15f);IdealDaylightCoverage.darkWeights(c,darkSat,.35f,dark,0);for(int j=0;j<6;j++)memo[off+j]+=blend*(dark[j]-memo[off+j]);}
  // Source-local neutral protection and truthful teal pigment ratio.
  float shade=ramp((118-l)/22f)*ramp((b-r+7)/14f)*ramp((g-r+7)/14f);
  float blueMask=ramp((b-r-6)/16f)*ramp((b-g-1)/14f);
  float neutralMask=ramp((24-Cartoon.spread(r,g,b))/13f)*ramp((l-95)/20f)*ramp((245-l)/15f);
  // In warm gold/skin scenes, remove false green from neutral and dark
  // material without suppressing real cyan in the surrounding fabric.
  float teal=festiveTeal?ramp((g-r-14)/25f)*ramp((b-r-10)/20f)*ramp((g-b+12)/18f):0f;
  float m=festiveTeal?memo[off+5]*Math.max(Math.max(shade*.7f*(1-teal),blueMask*.5f*ramp((b-g-12)/20f)),neutralMask*.85f)
     :warmGold?memo[off+5]*Math.max(Math.max(shade*.93f,blueMask*.5f*ramp((b-g-12)/20f)),neutralMask*.9f)
     :memo[off+5]*greenScale*Math.max(Math.max(shade*.65f,blueMask),neutralMask);
  memo[off+5]-=m;
  // Preserve brightness when substituting a neutral anchor in a nearly neutral source.
  float n=m*neutralMask;
  float wgt=IdealDaylightCoverage.clip((IdealMixedInk.Y[5]-IdealMixedInk.Y[0])/(IdealMixedInk.Y[1]-IdealMixedInk.Y[0]))*ramp((l-104)/30f);
  memo[off+1]+=n*wgt;memo[off]+=n*(1-wgt);memo[off+4]+=m-n;
  // A dark green shadow is not a blue surface. Reduce excess dark green
  // coverage towards its neutral black anchor, independently of cyan.
  float darkGreen=ramp((g-b-3)/13f)*ramp((g-r-5)/15f)*ramp((b-r+6)/10f)*ramp((112-l)/14f);
  float rm=memo[off+5]*darkGreen*darkGreenScale;memo[off+5]-=rm;memo[off]+=rm;
  // Slight red suppression only in truly cool dark material; do not mute true warm/rose.
  float redMask=ramp((b-r+4)/8f)*ramp((g-r+4)/8f)*ramp((110-l)/8f);
  if(l<108&&b>=r-3&&g>=r-5)redMask+=hard*(1-redMask);m=memo[off+3]*Math.max(shade*redScale,redMask*.98f);memo[off+3]-=m;memo[off]+=m;
  m=memo[off+2]*Math.max(shade,Math.max(blueMask,neutralMask));memo[off+2]-=m;memo[off]+=m*.3f;memo[off+4]+=m*.7f;
  if(festiveTeal){
   // Match saturated teal to the physical green/blue edge. Blend the
   // nearest RGB ratio with the hue-ray ratio; keep neutral anchors for
   // darker/lighter teal instead of inserting high-contrast white dots.
   float f=teal*ramp((l-55)/25f)*ramp((165-l)/35f);
   if(f>0){
    float ratio=(b-g)/(float)Math.min(-1,r-g);
    float qHue=IdealDaylightCoverage.clip((40-48*ratio)/(80-24*ratio));
    float qRgb=IdealDaylightCoverage.clip(((g-112)*-24f+(b-72)*56f)/(24f*24f+56f*56f));
    float q=qRgb+.25f*(qHue-qRgb),ym=IdealMixedInk.Y[5]*(1-q)+IdealMixedInk.Y[4]*q;
    float white=IdealDaylightCoverage.clip((l-ym)/(IdealMixedInk.Y[1]-ym))*.5f*ramp((l-115)/25f);
    float black=IdealDaylightCoverage.clip((ym-l)/(ym-IdealMixedInk.Y[0]));
    float mass=Math.max(0,1-white-black);
    for(int j=0;j<6;j++)memo[off+j]*=1-f;
    memo[off]+=f*black;memo[off+1]+=f*white;memo[off+4]+=f*mass*q;memo[off+5]+=f*mass*(1-q);
   }
  }
  m=memo[off]*whiteBoost*ramp((l-175)/55f);memo[off]-=m;memo[off+1]+=m;
 }
 float ex=0;for(int j=0;j<6;j++){float f=memo[off+j],res=row[z+j];if(f<=.00001f){ex+=res;res=0;}err[j]=f+res;}
 int anchor=memo[off+1]>memo[off]?1:0;err[anchor]+=ex;int pick=anchor;float best=-Float.MAX_VALUE;
 for(int j=0;j<6;j++){if(memo[off+j]<=.00001f&&j!=anchor)continue;float score=err[j]+(festiveTeal?.025f:.045f)*IdealMintGrain.blueNoiseThreshold(x+13*j,y+29*j);if(score>best){best=score;pick=j;}}
 err[pick]-=1;
 for(int j=0;j<co.length;j+=3){int dx=dir*co[j],dy=co[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float f=co[j+2]/4f;float[]d=dy==0?row:next;for(int k2=0;k2<6;k2++)d[z+dx*6+k2]+=err[k2]*f;}
 raw[i/2]|=(byte)(Photo.codes[pick]<<((i&1)==0?4:0));
 }float[]t=row;row=next;next=t;Arrays.fill(next,0);}
 return raw;
 }
}
