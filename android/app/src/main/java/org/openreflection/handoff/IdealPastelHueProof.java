// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** Compare actual prepared source families and packed paper output, not
 * source names or one global score. Preserve the complete parent on rejection. */
final class IdealPastelHueProof {
 private IdealPastelHueProof(){}
 static int family(int c){
  int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);
  if(l<105)return 0;
  if(l>235&&span<13)return 1;
  if(span<13)return 2;
  if(r-g>5&&b-g>10&&b>=r-8)return 3;
  if(r-g>8&&r>=b-8&&b-g>-5)return 4;
  if(g-r>9&&b-r>9&&Math.abs(b-g)<55)return 5;
  if(b-r>9&&b-g>4)return 6;
  if(g-r>7&&g-b>8)return 7;
  if(r-b>12&&g-b>3)return 8;
  return 9;
 }
 static double[][] material(int[]source,byte[]raw){
  int w=FrameTools.width(source),h=source.length/w,step=Math.max(2,Math.round(w*9/1200f)),bins=10;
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
  int[]a=new int[8];int w=FrameTools.width(p);
  for(int i=0;i<p.length;i++){
   if(i%w==0)FrameTools.checkpoint(i/w);int c=p[i],family=family(c),ink=Vision.ink(raw,i),l=Quality.luma(c);
   if(l<65&&ink==1)a[0]++;
   if(l>180&&ink==0)a[1]++;
   if((family==5||family==6||family==3)&&ink==2)a[2]++;
   if(((family==4&&(c&255)>=(c>>8&255))||family==8)&&ink==5)a[3]++;
   if(family==1&&ink!=1)a[4]++;
   if(family==2&&(ink==2||ink==3||ink==5))a[5]++;
   if(l<105&&ink==1)a[6]++;
   if(l>180&&family==8&&ink==4)a[7]++;
  }
  return a;
 }
 static String rejection(int[]p,byte[]base,byte[]a){return rejection(p,base,a,null);}
 static String rejection(IdealProofContext proof){return rejection(proof.source,proof.baseline,proof.candidate,proof);}
 private static String rejection(int[]p,byte[]base,byte[]a,IdealProofContext proof){
  int w=FrameTools.width(p),h=p.length/w;
  int[]before=proof==null?artifacts(p,base):proof.beforePastel(),after=proof==null?artifacts(p,a):proof.afterPastel();
  float unit=p.length/1920000f;
  // Do not sacrifice a small dark detail or put visibly dark/coloured
  // flecks into bright paper to improve the global average.
  for(int j=0;j<before.length;j++)if(after[j]>before[j]+Math.max(3,150*unit)+.05f*before[j])return "spots "+j;
  double[]x,y;
  if(proof==null){
   ProofScore.Prepared pp=new ProofScore.Prepared(p,w,0,0,w,h);int[]display=new int[p.length];
   x=ProofScore.autoMetrics(pp,base,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);y=ProofScore.autoMetrics(pp,a,Studio.PAPER,0,1,false,PanelFidelity.Scene.GENERAL,display);
  }else{double[][]v=proof.scores();x=v[0];y=v[1];}
  if(y[0]-x[0]<.10||100*(y[1]-x[1])<.15)return "score "+(y[0]-x[0])+"/"+(100*(y[1]-x[1]));
  double[][]b=proof==null?material(p,base):proof.beforePastelMaterial(),z=proof==null?material(p,a):proof.afterPastelMaterial();double hueGain=0,hueSupport=0;
  for(int j=0;j<10;j++){
   if(b[3][j]<Math.max(12,p.length*.002))continue;
   if(z[0][j]>b[0][j]+Math.max(1.2,.045*b[0][j]))return "RGB family "+j+" "+b[0][j]+"/"+z[0][j];
   if(j>=3&&j<=8){
    if(z[1][j]>b[1][j]+Math.max(5,.12*b[1][j]))return "hue family "+j+" "+b[1][j]+"/"+z[1][j];
    if(z[2][j]>b[2][j]+Math.max(2.5,.10*b[2][j])){
     boolean hueTradeoff=z[0][j]<=.92*b[0][j]&&z[1][j]<=b[1][j]-5
         &&z[2][j]<=b[2][j]+Math.max(7,.35*b[2][j]);
     if(!hueTradeoff)return "chroma family "+j+" "+b[2][j]+"/"+z[2][j];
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
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels);
  int[]trial=source.clone();byte[]candidate=IdealPastelHue.raster(trial);
  if(rejection(source,baseline,candidate)!=null)return baseline;
  System.arraycopy(trial,0,pixels,0,pixels.length);return candidate;
 }
}
