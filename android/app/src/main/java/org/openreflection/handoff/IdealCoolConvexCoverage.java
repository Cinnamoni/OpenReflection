// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/** Cool, muted illustration palettes: solve a bounded six-pigment coverage
 * from the source-referred paper colours. Exact affine face solutions avoid
 * an arbitrary opposing pigment when the reflective gamut is restricted.
 * Deep shadow anchors and real glints remain the parent's exact pixels.
 * No spectral LUT, camera calibration or other profile changes. */
final class IdealCoolConvexCoverage {
 private IdealCoolConvexCoverage(){}
 static boolean accepts(IdealSamples s){
  if(s==null||s.n==0)return false;long n=s.n;
  return 100L*s.bright>=2*n&&100L*s.bright<=35*n&&100L*s.dark>=8*n&&100L*s.dark<=40*n
    &&100L*s.muted>=60*n&&100L*s.cyan>=25*n&&100L*s.blue>=5*n&&100L*s.blue<=55*n
    &&100L*s.green<=6*n&&100L*s.red<=8*n&&100L*s.gold<=10*n&&100L*s.skin<=10*n;
 }

 static float r(float x){return IdealCyanMaterial.ramp(x);}
 static final float[]Y=IdealMixedInk.Y,U=IdealMixedInk.U,V=IdealMixedInk.V;
 static final class Face{final int[]ks;final double[][]inv;Face(int[]ks,double[][]inv){this.ks=ks;this.inv=inv;}}
 static double[][] invert(double[][]a){int n=a.length;double[][]m=new double[n][n*2];for(int j=0;j<n;j++){System.arraycopy(a[j],0,m[j],0,n);m[j][n+j]=1;}
 for(int j=0;j<n;j++){int p=j;for(int k=j+1;k<n;k++)if(Math.abs(m[k][j])>Math.abs(m[p][j]))p=k;if(Math.abs(m[p][j])<1e-7)return null;double[]t=m[j];m[j]=m[p];m[p]=t;double v=m[j][j];for(int k=0;k<2*n;k++)m[j][k]/=v;for(int i=0;i<n;i++)if(i!=j){v=m[i][j];for(int k=0;k<2*n;k++)m[i][k]-=v*m[j][k];}}
 double[][]out=new double[n][n];for(int i=0;i<n;i++)System.arraycopy(m[i],n,out[i],0,n);return out;}
 static List<Face> faces(float cw){List<Face>out=new ArrayList<>();for(int bits=1;bits<64;bits++){int n=Integer.bitCount(bits);if(n>4)continue;int[]ks=new int[n];int z=0;for(int k=0;k<6;k++)if((bits&(1<<k))!=0)ks[z++]=k;double[][]a=new double[n+1][n+1];for(int i=0;i<n;i++){int k=ks[i];for(int j=0;j<n;j++){int v=ks[j];a[i][j]=Y[k]*Y[v]+cw*(U[k]*U[v]+V[k]*V[v]);}a[n][i]=a[i][n]=1;}double[][]inv=invert(a);if(inv!=null)out.add(new Face(ks,inv));}return out;}
 static void solve(int c,float sat,float cw,float guard,float lift,float greenCost,float neutralYellow,float tealRed,List<Face>faces,float[]out,int off,double[]rhs,double[]f,double[]pen){
 int rr=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(rr,g,b);float blue=r((b-rr-3)/16f)*r((b-g+5)/15f),cool=r((Math.min(b,g)-rr+5)/16f),neu=r((20-span)/14f),teal=r((g-b+4)/17f)*r((g-rr-3)/15f),warm=r((rr-g-4)/12f)*r((g-b-2)/16f);
 float y=Math.max(48,Math.min(224,l+lift*r((95-l)/65f)*r((l-10)/25f))),u=(rr-g)*sat,v=(b-g)*sat;Arrays.fill(pen,0);
 pen[0]=guard*.4*r((l-175)/35f);pen[1]=guard*8.0*r((115-l)/38f);pen[2]=guard*(1.15*Math.max(cool,neu)+neutralYellow*neu*r((132-l)/35f));pen[3]=guard*(.55*Math.max(blue,neu*.7f)+tealRed*cool*r((18-Math.abs(b-g))/14f));pen[4]=guard*1.8*warm;pen[5]=guard*greenCost*Math.max(Math.max(blue*(1-.8f*teal),neu*.75f),warm);
 for(int k=0;k<6;k++)rhs[k]=Y[k]*y+cw*(U[k]*u+V[k]*v)-.5*pen[k];
 double best=Double.POSITIVE_INFINITY;Arrays.fill(out,off,off+6,0);
 for(Face face:faces){int n=face.ks.length;boolean ok=true;double ay=0,au=0,av=0,price=0;
 for(int i=0;i<n;i++){double z=face.inv[i][n];for(int j=0;j<n;j++)z+=face.inv[i][j]*rhs[face.ks[j]];if(z<-.000001){ok=false;break;}f[i]=Math.max(0,z);int k=face.ks[i];ay+=f[i]*Y[k];au+=f[i]*U[k];av+=f[i]*V[k];price+=f[i]*pen[k];}
 if(!ok)continue;double dy=ay-y,du=au-u,dv=av-v,score=dy*dy+cw*(du*du+dv*dv)+price;if(score<best){best=score;Arrays.fill(out,off,off+6,0);for(int i=0;i<n;i++)out[off+face.ks[i]]=(float)f[i];}}
 if(!Double.isFinite(best))out[off]=1;
 if(l<105){float rem=out[off+1]*(1-r((l-88)/17f));out[off+1]-=rem;out[off+4]+=rem*blue*.6f;out[off]+=rem*(1-blue*.6f);} if(l<64){out[off]+=out[off+1];out[off+1]=0;}
 }
 private static byte[] coverage(int[]p,byte[]base,float sat,float cw,float guard,float lift,float greenCost,int cut,int mode,float neutralYellow,float tealRed){int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*6],next=new float[row.length],err=new float[6],memo=new float[32768*6];int[]keys=new int[32768];boolean[]valid=new boolean[keys.length];List<Face>faces=faces(cw);double[]rhs=new double[6],f=new double[4],pen=new double[6];int[]co={1,0,2,-1,1,1,0,1,1};
 for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){int i=y*w+x,c=p[i],l=Quality.luma(c),rr=c>>16&255,g=c>>8&255,b=c&255,z=(x+1)*6,slot=c*0x9e3779b9>>>17,o=slot*6;boolean warm=rr-b>9&&g-b>3;int span=Cartoon.spread(rr,g,b);
 if(l<=cut||l>235&&span<14){IdealMoonlitCoverage.put(raw,i,Vision.ink(base,i));continue;}
 if(!valid[slot]||keys[slot]!=c){valid[slot]=true;keys[slot]=c;solve(c,sat,cw,guard,lift,greenCost,neutralYellow,tealRed,faces,memo,o,rhs,f,pen);}
 float t=0;int anchor=0;for(int k=0;k<6;k++){float v=row[z+k],q=memo[o+k];if(q<=.00001f){t+=v;v=0;}err[k]=q+v;if(q>memo[o+anchor])anchor=k;}err[anchor]+=t;float best=-Float.MAX_VALUE;int pick=anchor;for(int k=0;k<6;k++){if(memo[o+k]<=.00001f)continue;float sc=err[k]+.025f*IdealMintGrain.blueNoiseThreshold(x+13*k,y+29*k);if(sc>best){best=sc;pick=k;}}err[pick]-=1;
 for(int q=0;q<co.length;q+=3){int dx=dir*co[q],dy=co[q+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float s=co[q+2]/4f;float[]d=dy==0?row:next;for(int k=0;k<6;k++)d[z+dx*6+k]+=err[k]*s;}IdealMoonlitCoverage.put(raw,i,pick);
 }float[]t=row;row=next;next=t;Arrays.fill(next,0);}return raw;}

 static byte[] raster(int[]source,byte[]baseline){
  return coverage(source,baseline,.9f,1.3f,650,8,3.2f,65,0,.7f,1f);
 }
 static boolean improved(int[]source,byte[]baseline,byte[]candidate){
  if(Arrays.equals(baseline,candidate))return false;
  IdealProofContext proof=new IdealProofContext(source,baseline,candidate);
  if(!IdealSaturatedBlueBudget.noNewArtifacts(proof))return false;
  if(IdealNightFloor.rejection(source,baseline,candidate)!=null||IdealPastelHueProof.rejection(proof)!=null||IdealMixedInkProof.rejection(proof)!=null)return false;
  int w=FrameTools.width(source),h=source.length/w,b=IdealLuminousGlass.glints(source,baseline,w,h),a=IdealLuminousGlass.glints(source,candidate,w,h);
  return b-a<=Math.max(10,100*source.length/1920000f)+.015f*b;
 }
 static byte[] select(int[]pixels,IdealYellowFeedback.Pass parent){
  int[]source=pixels.clone();byte[]baseline=parent.render(pixels),candidate=raster(source,baseline);
  if(!improved(source,baseline,candidate))return baseline;
  for(int i=0;i<pixels.length;i++)pixels[i]=Photo.palette[Vision.ink(candidate,i)];
  return candidate;
 }
}
