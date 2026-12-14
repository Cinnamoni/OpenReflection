package org.openreflection.handoff;

final class Geometry {
 static final String[] names={"Honeycomb","Star Tone","Sakura"};
 static final String[] hints={"Staggered hexagonal dots. Try 12 px for fine detail.","Five-pointed stars. Try 20 px for clearer tips.","Five rounded cherry blossom petals. Try 24 px for larger blooms."};
 static boolean valid(int mode){return mode>=35&&mode<=37;}
 final int w,h;
 final int[] tile;
 int at(int x,int y){return tile[y%h*w+x%w];}
 Geometry(int mode,int size){
  w=size;
  h=mode==35?2*(int)Math.round(size*Math.sqrt(3)/2):size;
  tile=new int[w*h];
  double[] score=new double[tile.length];
  Integer[] order=new Integer[tile.length];
  for(int i=0;i<tile.length;i++){
   order[i]=i;
   double x=(i%w+.5)/w-.5,y=(i/w+.5)/h-.5;
   if(mode==35){
    // A centre cell plus four quarter cells at the corners of the repeat.
    x=Math.abs(x);y=Math.abs(y);
    score[i]=Math.min(hex(x,y),hex(.5-x,.5-y));
   }else{
    double radius=Math.hypot(x,y);
    double angle=Math.abs(Math.IEEEremainder(Math.atan2(x,-y),2*Math.PI/5));
    if(mode==36){
     // Project onto a straight segment from the outer point to the inner valley.
     score[i]=radius*(Math.cos(angle)+Math.sin(angle)*Math.tan(2*Math.PI/5));
    }else{
     double petal=.76+.24*Math.cos(5*angle)-.12*Math.exp(-angle*angle*220);
     score[i]=radius/petal;
    }
   }
  }
  // Equal coverage steps even where many samples lie on a single straight edge.
  java.util.Arrays.sort(order,(a,b)->Double.compare(score[a],score[b]));
  for(int j=0;j<tile.length;j++)tile[order[j]]=(2*j+1)*128/tile.length;
 }
 static double hex(double x,double y){return Math.max(x,.5*x+1.5*y);}
}
