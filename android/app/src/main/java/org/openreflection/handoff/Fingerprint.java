// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

// Periodic, warped ridge fields. The two cores per tile are offset to avoid
// rows of identical concentric circles. Only ranks are cached, never photos.
final class Fingerprint {
 static final int MODE=43;
 static final String NAME="Fingerprint";
 private static volatile Fingerprint last;
 static Fingerprint screen(int size){
  int pitch=Math.max(3,Math.min(16,(size+1)/2));
  Fingerprint f=last;
  if(f==null||f.pitch!=pitch)last=f=new Fingerprint(pitch);
  return f;
 }
 final int pitch,width,height;
 final byte[] ranks;
 int at(int x,int y){return ranks[(y%height)*width+x%width]&255;}
 private static double wrap(double a,double period){return a-period*Math.rint(a/period);}
 private Fingerprint(int pitch){
  this.pitch=pitch;width=32*pitch;height=44*pitch;
  ranks=new byte[width*height];
  int[] counts=new int[4096];
  short[] bins=new short[ranks.length];
  double tau=2*Math.PI;
  for(int y=0;y<height;y++){
   double v=(y+.5)/pitch;
   double skew=2.4*Math.sin(tau*v/44)+.65*Math.sin(tau*v/22+.4);
   for(int x=0;x<width;x++){
    double u=(x+.5)/pitch;
    double a=u+skew+.32*Math.sin(tau*(u/16+v/22));
    double b=v+1.25*Math.sin(tau*u/32)+.24*Math.cos(tau*(u/8-v/22));
    double dx=wrap(a-9,32),dy=wrap(b-12,44);
    // A whorl with a split ridge around the core, and an elongated loop.
    double distance=Math.hypot(dx,dy*.77);
    double whorl=distance+Math.atan2(dy*.77,dx)/tau;
    double rx=wrap(a-24,32),ry=wrap(b-33,44);
    double loop=Math.hypot(rx,Math.max(0,Math.abs(ry)-2.4)*.84);
    // Join the fields in phase space. A narrow transition forms the deltas.
    double mix=SpectraLooks.ramp(.5+(distance-loop)*.42);
    double score=(1-mix)*Math.cos(tau*whorl)+mix*Math.cos(tau*loop);
    int bin=(int)((score+1)*2047.5+.5);
    bins[y*width+x]=(short)bin;
    counts[bin]++;
   }
  }
  // Rank the entire tile to preserve tone coverage even at ridge junctions.
  int sum=0;
  for(int i=0;i<counts.length;i++){int n=counts[i];counts[i]=sum;sum+=n;}
  for(int i=0;i<bins.length;i++)ranks[i]=(byte)((2 * counts[bins[i]]++ + 1)*128/bins.length);
 }
}
