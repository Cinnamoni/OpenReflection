// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

// Full-resolution colour Kuwahara. Soft quadrant selection prevents ties on
// ramps from shifting a gradient in the direction of the first quadrant.
final class InkWash {
 static final int DEFAULT=65;

 static void filter(int[] p,int amount){
  if(amount<=0)return;
  int w=FrameTools.width(p),h=p.length/w;
  int radius=w>=600?2:1;
  int[] src=p.clone();
  float power=Math.min(100,amount)*.01f;
  int count=(radius+1)*(radius+1);
  float norm=1f/(count*count);
  for(int y=radius;y<h-radius;y++){
   FrameTools.checkpoint(y);
   for(int x=radius;x<w-radius;x++){
    int i=y*w+x,c=src[i],r=c>>16&255,g=c>>8&255,b=c&255;
    if(c==src[i-1]&&c==src[i+1]&&c==src[i-w]&&c==src[i+w])continue;
    float rr=0,gg=0,bb=0,total=0,min=Float.MAX_VALUE;
    for(int sy=-1;sy<=1;sy+=2)for(int sx=-1;sx<=1;sx+=2){
     int sr=0,sg=0,sb=0,sum2=0;
     for(int dy=0;dy<=radius;dy++){
      int at=i+dy*sy*w;
      for(int dx=0;dx<=radius;dx++,at+=sx){
       int v=src[at],a=v>>16&255,d=v>>8&255,e=v&255;
       sr+=a;sg+=d;sb+=e;sum2+=a*a+d*d+e*e;
      }
     }
     float variance=(count*sum2-sr*sr-sg*sg-sb*sb)*norm;
     min=Math.min(min,variance);
     float weight=1f/(48+variance);
     weight*=weight;
     rr+=weight*sr;gg+=weight*sg;bb+=weight*sb;total+=weight;
    }
    // A thin stroke or an eye glint has no quiet quadrant. Also guard
    // chromatic edges that have very little luminance contrast.
    if(min>=1500)continue;
    float scale=1f/(total*count);
    float dr=rr*scale-r,dg=gg*scale-g,db=bb*scale-b;
    float gap=Math.max(Math.abs(dr),Math.max(Math.abs(dg),Math.abs(db)));
    float blend=power*(1-min/1500f)*Math.min(1f,Math.max(0f,(42-gap)/22f));
    p[i]=Ultra.rgb(Math.round(r+dr*blend),Math.round(g+dg*blend),Math.round(b+db*blend));
   }
  }
 }
}
