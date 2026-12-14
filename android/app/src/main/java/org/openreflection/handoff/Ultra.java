package org.openreflection.handoff;
import java.util.*;
final class Ultra {
 // Fine, medium, shadow lift, texture diffusion, edge threshold
 static final int[][] tuning={{55,34,10,55,56},{74,48,14,82,64},{36,20,4,16,36},
  {25,22,9,24,60},{82,26,0,0,30},{40,56,8,43,68},{52,32,6,50,60}};
 static int ch(int c,int s){return c>>s&255;}
 static int rgb(int r,int g,int b){return 0xff000000|Render.clip(r)<<16|Render.clip(g)<<8|Render.clip(b);}
 static int diff(int a,int b){return Math.abs(Quality.luma(a)-Quality.luma(b));}
 static int avg(int[] t,int w,int h,int x,int y,int r){
  int x0=Math.max(0,x-r),x1=Math.min(w,x+r+1),y0=Math.max(0,y-r),y1=Math.min(h,y+r+1);
  return (t[y1*(w+1)+x1]-t[y0*(w+1)+x1]-t[y1*(w+1)+x0]+t[y0*(w+1)+x0])/((x1-x0)*(y1-y0));
 }
 static byte[] enhance(int[] p,Look v){
  int w=FrameTools.width(p),h=p.length/w;
  int[] sum=new int[(w+1)*(h+1)],a=tuning[v.profile.ordinal()<tuning.length?v.profile.ordinal():0];
  byte[] region=new byte[p.length];
  for(int y=0;y<h;y++)for(int x=0,s=0;x<w;x++){
   s+=Quality.luma(p[y*w+x]);sum[(y+1)*(w+1)+x+1]=s+sum[y*(w+1)+x+1];
  }
  for(int y=0,i=0;y<h;y++)for(int x=0;x<w;x++,i++){
   int c=p[i],l=Quality.luma(c),fine=l-avg(sum,w,h,x,y,1),mid=l-fine-avg(sum,w,h,x,y,5);
   int peak=Math.max(x+1<w?diff(c,p[i+1]):0,y+1<h?diff(c,p[i+w]):0);
   int r=ch(c,16),g=ch(c,8),b=c&255;
   boolean skin=r>g&&g>b&&r-b>14&&r-b<112&&l>55&&l<230;
   int edge=peak>a[4]+(70-v.edges())/3?1:0;
   region[i]=(byte)(edge!=0?2:skin&&v.profile==Profile.PEOPLE?0:Math.abs(fine)>5||peak>12?1:0);
   int delta=(Math.abs(fine)<4?0:fine*a[0]*v.sharp/10000)+mid*a[1]*v.clarity/5000;
   if(edge!=0||skin&&v.profile==Profile.PEOPLE)delta/=3;
   delta=Math.max(-16,Math.min(16,delta))+a[2]*Math.min(l,Math.max(0,140-l))/70;
   p[i]=rgb(r+delta,g+delta,b+delta);
  }
  return region;
 }
 // Enumerate single inks, pairs and triples in eighths. Score the spatial
 // average in perceptual space, using measured paper black and white.
 static final class Table {
  final int[] palette,cells=new int[17*17*17];
  Table(int[] inks){
   palette=inks.clone();
   ArrayList<int[]> recipes=new ArrayList<>();
   for(int i=0;i<6;i++)for(int j=i;j<6;j++)for(int k=j;k<6;k++)
    for(int a=1;a<=8;a++)for(int b=0;b<=8-a;b++){
     int d=8-a-b;
     if((b==0?j!=i:j==i)||(d==0?k!=j:k==j||b==0))continue;
     int[] m=new int[3];
     for(int t=0;t<3;t++){
      int s=16-t*8;
      m[t]=LabSheet.mix(inks,i,j,k,a,b,d,s);
     }
     recipes.add(new int[]{i|j<<3|k<<6|a<<9|(a+b)<<13,rgb(m[0],m[1],m[2]),d>0?2:b>0?1:0});
    }
   double[][] points=new double[recipes.size()][];
   for(int i=0;i<points.length;i++)points[i]=Colour.lab(recipes.get(i)[1]);
   for(int n=0;n<cells.length;n++){
    int r=n/289,g=n/17%17,b=n%17;
    int lo=Quality.luma(inks[0]),range=Quality.luma(inks[1])-lo;
    double[] q=Colour.lab(rgb(lo+r*range/16,lo+g*range/16,lo+b*range/16));
    double best=100;
    for(int i=0;i<points.length;i++){
     int[] rec=recipes.get(i);
     if(r==g&&g==b&&(rec[0]>>6&7)>1)continue;
     double[] t=points[i];double x=q[0]-t[0],y=q[1]-t[1],z=q[2]-t[2];
     double e=x*x+1.35*(y*y+z*z)+rec[2]*.000035;
     if(e<best){best=e;cells[n]=rec[0];}
    }
   }
  }
 }
 static Table last;
 static synchronized Table table(int[] inks){
  if(last==null||!Arrays.equals(inks,last.palette))last=new Table(inks);
  return last;
 }
 static int bin(int c,int jitter){return (Render.clip(c)*16+jitter)/255;}
}
