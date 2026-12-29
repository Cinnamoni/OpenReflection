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
  // Honeycomb and Sakura have offset rows. Star retains its original
  // square repeat and exact thresholds.
  h=mode==35||mode==37?2*(int)Math.round(size*Math.sqrt(3)/2):size;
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
   }else if(mode==37){
    // Work in units of the horizontal flower spacing (not the tall tile
    // height) so petals stay circular instead of being stretched.
    double halfHeight=.5*h/w;
    y=(i/w+.5)/w-halfHeight;
    // One blossom in the centre and four quarter blossoms on the
    // corners complete a periodic staggered wall of flowers. Alternate
    // the orientation of each row, including across the repeat seam.
    score[i]=blossomScreen(x,y,halfHeight);
   }else{
    double radius=Math.hypot(x,y);
    double angle=Math.abs(Math.IEEEremainder(Math.atan2(x,-y),2*Math.PI/5));
    // Project onto a straight segment from the outer point to the inner valley.
    score[i]=radius*(Math.cos(angle)+Math.sin(angle)*Math.tan(2*Math.PI/5));
   }
  }
  // Equal coverage steps even where many samples lie on a single straight edge.
  java.util.Arrays.sort(order,(a,b)->Double.compare(score[a],score[b]));
  for(int j=0;j<tile.length;j++)tile[order[j]]=(2*j+1)*128/tile.length;
 }
 static double blossomScreen(double x,double y,double halfHeight){
  double best=blossom(x,y,0);
  for(int sx=-1;sx<=1;sx+=2)for(int sy=-1;sy<=1;sy+=2)
   best=Math.min(best,blossom(x-sx*.5,y-sy*halfHeight,Math.PI/5));
  return best;
 }
 // Five rounded petals, each scored by an elliptical distance field.
 // A small outer cleft gives the cherry-blossom silhouette, and a
 // centre relief separates the petals in lighter tones. Global ranking
 // below still assigns exactly the same ordered coverage as other screens.
 static double blossom(double x,double y,double rotation){
  double radius=Math.hypot(x,y);
  double angle=Math.abs(Math.IEEEremainder(Math.atan2(x,-y)-rotation,2*Math.PI/5));
  double along=radius*Math.cos(angle),across=radius*Math.sin(angle);
  double body=Math.hypot((along-.225)/.208,across/.135);
  double notch=1.23-Math.hypot((along-.445)/.084,across/.064);
  return Math.max(body,Math.max(notch,1.20-radius/.08));
 }
 static double hex(double x,double y){return Math.max(x,.5*x+1.5*y);}
}
