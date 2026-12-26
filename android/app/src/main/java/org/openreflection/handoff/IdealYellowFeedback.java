// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
final class IdealYellowFeedback {
 private static final float penalty=21000f,damp=.12f,targetMix=.6f,greenPenalty=.8f,whitePenalty=22000f;
 private static final float paleFactor=.7f,blueFactor=1,darkFactor=1,confidenceFloor=.1f;
 private IdealYellowFeedback(){}
 static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
 static float mask(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,y=Quality.luma(c),span=Cartoon.spread(r,g,b);
  float neutral=ramp((28-span)/18f),blue=ramp((b-r-3)/17f)*ramp((b-g+2)/14f);
  float cool=ramp((b-r+4)/13f)*ramp((g-r+7)/14f);
  float dark=Math.max(cool,neutral)*ramp((130-y)/40f);
  float pale=neutral*ramp((y-95)/30f)*ramp((245-y)/25f);
  float mid=blue*ramp((y-45)/25f)*ramp((242-y)/35f);
  return Math.max(dark*darkFactor,Math.max(pale*paleFactor,mid*blueFactor));
 }
 static float confidence(int t,int c,float m){return m==0?0:m*(confidenceFloor+(1-confidenceFloor)*IdealSpectralEstimate.confidence(t,c));}
 static int target(int t,int c,int[][]pal,float m){
  return IdealPaperMix.target(t,c,pal,m,targetMix);
 }
 static int choose(int ink,int c,float[]rgb,int[][]pal,float m){
  if(m==0)return ink;
  int y=Quality.luma(c);float wp=whitePenalty*ramp((130-y)/55f);
  if(ink!=2&&!(ink==1&&wp>0))return ink;
  float best=IdealWarmToneInk.distance(rgb,pal[ink])+m*(ink==2?penalty:wp);int out=ink;
  for(int i=0;i<6;i++)if(i!=2){
   float extra=m*(i==1?Math.max(wp,penalty*.9f*ramp((115-y)/45f)):i==5?penalty*greenPenalty:i==3?penalty*.25f:0);
   float d=IdealWarmToneInk.distance(rgb,pal[i])+extra;if(d<best){best=d;out=i;}
  }return out;
 }
 static float transport(int k,float m){return k==0?1:1-damp*m*(k==1?1:.5f);}
 static byte[] base(int[] pixels,Panel ideal){
  int w=FrameTools.width(pixels),h=pixels.length/w;byte[]raw=new byte[pixels.length/2];
  float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3];int[][]pal=new int[6][3];
  for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
  // Exact hits only. Error transport and pigment choice stay in scan order.
  int[] keys=new int[4096],targets=new int[4096];
  float[] weights=new float[4096];
  boolean[] valid=new boolean[4096];
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
   int i=y*w+x,p=(x+1)*3,c=pixels[i],key=0,t;
   int slot=(c*0x9e3779b9)>>>20;
   float m;
   if(valid[slot]&&keys[slot]==c){
    t=targets[slot];m=weights[slot];
   }else{
    t=ideal.mapped(IdealLight.target(c));
    m=confidence(t,c,mask(c));t=target(t,c,pal,m);
    keys[slot]=c;targets[slot]=t;weights[slot]=m;valid[slot]=true;
   }
   for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[p+k]));key=key<<6|((int)rgb[k]>>2);}
   int pick=ideal.choose(key),ink=choose(pick,c,rgb,pal,m);pixels[i]=Photo.palette[ink];raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));
   for(int j=0;j<12;j+=3){int dx=dir*Render.kernels[0][j],dy=Render.kernels[0][j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=Render.kernels[0][j+2]/16f;float[]dest=dy==0?row:next;
    for(int k=0;k<3;k++)dest[p+3*dx+k]+=(rgb[k]-pal[ink][k])*scale*transport(k,m);
   }
  }float[]tmp=row;row=next;next=tmp;java.util.Arrays.fill(next,0);}
  return raw;
 }

 /** Evaluate the alternative only when a real out-of-hue yellow burden is
  * present in the existing packed render. Keep source/parent unchanged if
  * the alternative fails the paper-color, grain or pigment checks. */
 interface Pass {byte[] render(int[] pixels);}
 static byte[] select(int[] pixels,Pass parent,Pass guarded){
    int w=FrameTools.width(pixels),h=pixels.length/w;
    int[] source=pixels.clone();
    byte[] baseline=parent.render(pixels);
    int minimum=Math.max(30, Math.round(pixels.length*(3000f/1920000f)));
    int[] before=artifacts(source,baseline,w,h);
    if(before[0]<minimum||IdealYellowGrid.data()==null)return baseline;
    int[] trial=source.clone();
    byte[] alternative=guarded.render(trial);
    int[] after=artifacts(source,alternative,w,h);
    int removed=before[0]-after[0];
    if(removed<.12f*before[0])return baseline;
    float unit=pixels.length/1920000f;
    if(after[2]-before[2]>Math.max(2,64*unit)+.02f*removed
        ||after[3]-before[3]>Math.max(2,200*unit)+.06f*removed
        ||after[1]-before[1]>Math.max(2,100*unit)+.02f*removed
        ||Math.abs(after[4]-before[4])>Math.max(10,240*unit)+.025f*before[4])return baseline;
    // Full-resolution paper simulation scores use the actual prepared
    // source, so adjustments by the user remain the intended reference.
    int[] display=new int[pixels.length];
    ProofScore.Prepared prepared=new ProofScore.Prepared(source,w,0,0,w,h);
    double[] a=ProofScore.autoMetrics(prepared,baseline,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
    double[] b=ProofScore.autoMetrics(prepared,alternative,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
    if(b[0]-a[0]<.04||100*(b[1]-a[1])<.02)return baseline;
    System.arraycopy(trial,0,pixels,0,pixels.length);
    return alternative;
 }
 static int[] artifacts(int[] source,byte[] packed,int w,int h){
    int[] totals=new int[5];
    RenderWorkers.ranges(h,(long)w*h,(start,end)->{
     int[] count=new int[5];
     for(int y=start;y<end;y++){FrameTools.checkpoint(y);for(int x=0;x<w;x++){
        int i=y*w+x,ink=Vision.ink(packed,i);
        if(ink!=1&&ink!=2&&ink!=5)continue;
        int c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
        boolean dark=l<108&&b>=r-3&&g>=r-5;
        boolean blue=l>=108&&b-r>10&&b-g>4;
        boolean neutral=l>=108&&l<235&&Cartoon.spread(r,g,b)<=18;
        if(dark||blue||neutral){if(ink==2)count[0]++;if(ink==5)count[1]++;}
        if(l<64&&ink==1)count[2]++;if(dark&&ink==1)count[3]++;
        // This is the same mutually exclusive warm source family as
        // the audit: skin/blush is not counted as a true gold surface.
        boolean skin=l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38;
        if(!dark&&!blue&&!neutral&&!skin&&l>100&&g-b>17&&r-g>7&&ink==2)count[4]++;
     }}
     synchronized(totals){for(int k=0;k<count.length;k++)totals[k]+=count[k];}
    });
    return totals;
 }
}
