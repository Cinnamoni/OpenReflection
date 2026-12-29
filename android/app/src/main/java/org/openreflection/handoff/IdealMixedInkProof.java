// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Compare actual prepared source families and packed paper output, not
 * source names or one global score. Preserve the complete parent on rejection. */
final class IdealMixedInkProof {
 private IdealMixedInkProof(){}
 static int family(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
  if(l<78&&span<32)return 0; // dark hair/neutral detail
  if(l<108&&r-b>10&&g-b>3)return 1; // warm shadow
  if(l<108&&b-r>6&&b-g>1)return 2; // cool shadow
  if(l>235&&span<15)return 3; // true white glint
  if(l>105&&span<18)return 4; // pale cloth/neutral
  if(l>=95&&l<236&&r-g>=7&&r-g<=50&&g-b>=-5&&g-b<=38)return 5; // skin
  if(l>100&&r-g>7&&g-b>17&&r-g<=45)return 6; // golden yellow
  if(l>80&&r-g>35&&r-b>25&&g-b>0)return 7; // orange/scarlet
  if(r-g>4&&b-g>10&&b>=r-7)return 8; // violet
  if(r-g>12&&b-g>4&&r>=b-10)return 9; // rose
  if(g-r>8&&b-r>8&&Math.abs(b-g)<55)return 10; // cyan
  if(b-r>9&&b-g>4)return 11; // blue
  if(g-r>7&&g-b>8)return 12; // green
  return 13;
 }
 static double[][] material(int[]source,byte[]raw){
  int w=FrameTools.width(source),h=source.length/w,step=Math.max(2,Math.round(w*9/1200f)),bins=14;
  double[][]result=new double[6][bins];double[][]opponent=new double[4][bins];long[]count=new long[bins],chromCount=new long[bins];int[]votes=new int[bins];
  for(int y=0;y<h;y+=step){FrameTools.checkpoint(y);for(int x=0;x<w;x+=step){
   Arrays.fill(votes,0);int n=0;long sr=0,sg=0,sb=0,dr=0,dg=0,db=0;
   for(int yy=y;yy<Math.min(y+step,h);yy++)for(int xx=x;xx<Math.min(x+step,w);xx++){
    int i=yy*w+xx,c=source[i],d=Studio.PAPER[Vision.ink(raw,i)];n++;votes[family(c)]++;
    sr+=c>>16&255;sg+=c>>8&255;sb+=c&255;dr+=d>>16&255;dg+=d>>8&255;db+=d&255;
   }
   double r=(sr-dr)/(double)n,g=(sg-dg)/(double)n,b=(sb-db)/(double)n,rgb=r*r+g*g+b*b;
   double u=(sr-sg)/(double)n,v=(sb-sg)/(double)n,du=(dr-dg)/(double)n,dv=(db-dg)/(double)n;
   double ch=(u-du)*(u-du)+(v-dv)*(v-dv),mag=Math.hypot(u,v),pmag=Math.hypot(du,dv);
   double angle=Math.abs(Math.atan2(v,u)-Math.atan2(dv,du));angle=Math.min(angle,2*Math.PI-angle);if(pmag<1)angle=Math.PI/2;
   for(int j=0;j<bins;j++)if(votes[j]*2>=n){
    int m=votes[j];count[j]+=m;result[0][j]+=m*rgb;
    if(mag>=18){chromCount[j]+=m;result[1][j]+=m*angle;result[2][j]+=m*ch;opponent[0][j]+=m*u;opponent[1][j]+=m*v;opponent[2][j]+=m*du;opponent[3][j]+=m*dv;}
    result[4][j]+=m*pmag;
   }
  }}
  for(int j=0;j<bins;j++){
   result[0][j]=count[j]==0?0:Math.sqrt(result[0][j]/count[j]);
   result[1][j]=chromCount[j]==0?0:result[1][j]*180/(Math.PI*chromCount[j]);
   result[2][j]=chromCount[j]==0?0:Math.sqrt(result[2][j]/chromCount[j]);
   result[3][j]=count[j];result[4][j]/=Math.max(1,count[j]);
   if(chromCount[j]>0){
    double angle=Math.abs(Math.atan2(opponent[1][j],opponent[0][j])-Math.atan2(opponent[3][j],opponent[2][j]));
    result[5][j]=Math.min(angle,2*Math.PI-angle)*180/Math.PI;
    if(Math.hypot(opponent[2][j],opponent[3][j])<chromCount[j])result[5][j]=90;
   }
  }
  return result;
 }
 static int[] artifacts(int[]p,byte[]raw){
  int w=FrameTools.width(p),h=p.length/w;
  int[]cool=IdealYellowFeedback.artifacts(p,raw,w,h),warm=IdealWarmDusk.warmSpots(p,raw),a=new int[11];
  System.arraycopy(cool,0,a,0,4);System.arraycopy(warm,0,a,4,4);
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],l=Quality.luma(c),span=Cartoon.spread(c>>16&255,c>>8&255,c&255),ink=Vision.ink(raw,i);
   if(l>180&&ink==0)a[8]++;
   if(l>235&&span<15&&ink!=1)a[9]++;
   if(l<105&&ink==1)a[10]++;
  }
  return a;
 }
 static String rejection(int[]p,byte[]base,byte[]a){return rejection(p,base,a,false);}
 static String rejection(int[]p,byte[]base,byte[]a,boolean luminousRose){return rejection(p,base,a,luminousRose,null);}
 static String rejection(IdealProofContext proof){return rejection(proof.source,proof.baseline,proof.candidate,false,proof);}
 private static String rejection(int[]p,byte[]base,byte[]a,boolean luminousRose,IdealProofContext proof){
  int w=FrameTools.width(p),h=p.length/w;
  int[]before=proof==null?artifacts(p,base):proof.beforeMixed(),after=proof==null?artifacts(p,a):proof.afterMixed();
  float unit=p.length/1920000f;
  // Require the alternative to actually remove incompatible pigments.
  // Deep shadow whites must not increase, and none of the individual
  // colour or glint burdens may materially grow.
  int old=0,now=0;for(int j=0;j<8;j++){old+=before[j];now+=after[j];}
  int removed=old-now;
  if(old<Math.max(3,300*unit)||removed<.12f*old||after[2]>before[2])return "artifact burden";
  for(int j=0;j<11;j++){
   float allowance=Math.max(3,100*unit)+.03f*before[j];
   if(j==9)allowance=Math.max(8,150*unit)+.035f*before[j];
   if(after[j]>before[j]+allowance)return "spots "+j+" "+before[j]+"/"+after[j];
  }
  double[]x,y;
  if(proof==null){
   ProofScore.Prepared pp=new ProofScore.Prepared(p,w,0,0,w,h);int[]display=new int[p.length];
   x=ProofScore.autoMetrics(pp,base,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);y=ProofScore.autoMetrics(pp,a,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
  }else{double[][]v=proof.scores();x=v[0];y=v[1];}
  if(y[0]-x[0]<.13||100*(y[1]-x[1])<.12)return "score "+(y[0]-x[0])+"/"+(100*(y[1]-x[1]));
  double[][]b=proof==null?material(p,base):proof.beforeMixedMaterial(),z=proof==null?material(p,a):proof.afterMixedMaterial();double hueGain=0,hueSupport=0;
  for(int j=0;j<14;j++){
   if(b[3][j]<Math.max(12,p.length*.002))continue;
   if(z[0][j]>b[0][j]+Math.max(1.0,.045*b[0][j]))return "RGB family "+j+" "+b[0][j]+"/"+z[0][j];
   if(j>=5&&j<=12){
    if(z[1][j]>b[1][j]+Math.max(5,.12*b[1][j]))return "hue family "+j+" "+b[1][j]+"/"+z[1][j];
    if(z[2][j]>b[2][j]+Math.max(2.5,.10*b[2][j])){
     // In a six-ink gamut, a small chroma sacrifice can recover
     // a much more accurate hue. Allow it only with improved RGB
     // or independently improved local AND integrated hue, with no
     // material RGB regression.
     boolean hueGainLocal=z[0][j]<=.95*b[0][j]&&z[1][j]<=b[1][j]-3;
     boolean hueGainBoth=z[0][j]<=b[0][j]+.2&&z[1][j]<=b[1][j]-4&&z[5][j]<=b[5][j]-4;
     boolean hueTradeoff=(hueGainLocal||hueGainBoth)
         &&z[2][j]<=b[2][j]+Math.max(6,.25*b[2][j]);
     // In a luminous rose scene the prior mapped skin can
     // retain chroma by being much too dark. Prefer the substantially
     // closer brightness and hue only when the remaining chroma
     // sacrifice is bounded and the integrated skin hue is retained.
     boolean luminousSkin=luminousRose&&j==5&&z[0][j]<=.72*b[0][j]
         &&z[1][j]<=b[1][j]+2&&z[5][j]<=b[5][j]+3&&z[2][j]<=b[2][j]+9;
     if(!hueTradeoff&&!luminousSkin)return "chroma family "+j+" "+b[2][j]+"/"+z[2][j];
    }
    // A source hue is recovered at normal viewing distance by
    // the integrated pigment mixture, not individual grain cells.
    if(z[5][j]>b[5][j]+Math.max(5,.15*b[5][j]))return "integrated hue family "+j+" "+b[5][j]+"/"+z[5][j];
    hueGain+=b[3][j]*(b[5][j]-z[5][j]);hueSupport+=b[3][j];
   }
  }
  if(hueSupport>0&&hueGain/hueSupport<-.5)return "aggregate hue";
  return null;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){return select(pixels,parent,false);}
 static byte[] selectIllustratedGold(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  return illustratedGold(pixels,source,baseline);
 }
 private static byte[] illustratedGold(int[]pixels,int[]source,byte[]baseline){
  int[]trial=source.clone();byte[]candidate=IdealMixedInk.rasterIllustratedGold(trial);
  if(rejection(source,baseline,candidate,false)!=null)return baseline;
  System.arraycopy(trial,0,pixels,0,pixels.length);return candidate;
 }
 static byte[] selectFestivalBlue(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  int[]trial=source.clone();byte[]candidate=IdealMixedInk.rasterFestivalBlue(trial);
  if(rejection(source,baseline,candidate,false)!=null)return baseline;
  System.arraycopy(trial,0,pixels,0,pixels.length);return candidate;
 }
 static byte[] selectRose(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  // Try balanced hue, then recover additional skin chroma, then scarlet
  // chroma only if the parent proof identifies a colour/quality issue.
  // All variants must independently pass the same artifact and material
  // guards. Never escalate a variant that has introduced bad ink.
  for(int mode=1;mode<=3;mode++){
   int[]trial=source.clone();byte[]candidate=IdealMixedInk.rasterRose(trial,mode);
   String why=rejection(source,baseline,candidate,true);
   if(why==null){System.arraycopy(trial,0,pixels,0,pixels.length);return candidate;}
   if(why.startsWith("spots ")||why.equals("artifact burden"))break;
  }
  return baseline;
 }
 private static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent,boolean luminousRose){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  int[]trial=source.clone();byte[]candidate=IdealMixedInk.raster(trial);
  if(rejection(source,baseline,candidate,luminousRose)!=null){
   int w=FrameTools.width(source);
   // A previous accepted mixed-ink result remains exactly unchanged.
   // Only if it rejected, consider the separately guarded illustrated-gold budget.
   if(!luminousRose&&IdealMixedInk.acceptsIllustratedGold(IdealSamples.read(source,w,source.length/w)))
    return illustratedGold(pixels,source,baseline);
   return baseline;
  }
  System.arraycopy(trial,0,pixels,0,pixels.length);return candidate;
 }
}
