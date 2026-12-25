// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

final class IdealSpectralEstimate{
 static final int N=32;
 static float confidence(int t,int c){
  int r=c>>16&255,g=c>>8&255,b=c&255;
  int i=Math.min(N-1,Math.round((t>>16&255)*(N-1)/255f)),j=Math.min(N-1,Math.round((t>>8&255)*(N-1)/255f)),k=Math.min(N-1,Math.round((t&255)*(N-1)/255f));
  float[] old=IdealYellowGrid.data().model[(i*N+j)*N+k];int ri=Math.min(N-1,Math.round(r*(N-1)/255f)),gi=Math.min(N-1,Math.round(g*(N-1)/255f)),bi=Math.min(N-1,Math.round(b*(N-1)/255f));
  float[] w=IdealYellowGrid.data().weights[(ri*N+gi)*N+bi];
  float nr=0,ng=0,nb=0;for(int a=0;a<5;a++){nr+=w[a]*IdealPaperMix.P[a][0];ng+=w[a]*IdealPaperMix.P[a][1];nb+=w[a]*IdealPaperMix.P[a][2];}
  float sr=r/255f,sg=g/255f,sb=b/255f;
  float oldErr=(old[0]-sr)*(old[0]-sr)+(old[1]-sg)*(old[1]-sg)+(old[2]-sb)*(old[2]-sb);
  float newErr=(nr-sr)*(nr-sr)+(ng-sg)*(ng-sg)+(nb-sb)*(nb-sb);
  float gain=oldErr-newErr;
  return IdealYellowFeedback.ramp((old[3]-.008f)/.075f)*IdealYellowFeedback.ramp((gain+.005f)/.025f);
 }
}
