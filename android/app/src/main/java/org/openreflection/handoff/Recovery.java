package org.openreflection.handoff;
import java.util.Arrays;

final class Recovery {
 static final String[] names={"black","white","yellow","red","blue","green"};
 // White balance is used for checking hue only. Save the actual observations.
 static String solids(int[] p){
  if(Quality.luma(p[1])-Quality.luma(p[0])<36)
   return "Black and white are too close. Check the first two patches or use brighter, even light.";
  int[] ch=new int[3];
  for(int i=2;i<6;i++){
   for(int j=0;j<3;j++){
    int s=16-j*8,lo=Ultra.ch(p[0],s),hi=Ultra.ch(p[1],s);
    if(hi-lo<16)return "The white patch has a strong colour cast. Try diffuse daylight.";
    ch[j]=(Ultra.ch(p[i],s)-lo)*200/(hi-lo);
   }
   int r=ch[0],g=ch[1],b=ch[2];
   int margin=i==2?Math.min(r,g)-b:i==3?r-Math.max(g,b):i==4?b-Math.max(r,g):g-Math.max(r,b);
   int rawR=Ultra.ch(p[i],16),rawG=Ultra.ch(p[i],8),rawB=p[i]&255;
   int raw=i==2?Math.min(rawR,rawG)-rawB:i==3?rawR-Math.max(rawG,rawB):i==4?rawB-Math.max(rawR,rawG):rawG-Math.max(rawR,rawB);
   if(Math.max(margin,raw)<3)return "Check the "+names[i]+" patch. Tap its centre away from borders and reflections.";
  }
  for(int i=0;i<6;i++)for(int j=0;j<i;j++)if(Cartoon.distance(p[i],p[j])<9)
   return "The "+names[j]+" and "+names[i]+" patches look identical. Check the sample positions.";
  return null;
 }
 static int spot(int[] p,int w,int h,float x,float y){
  int rad=Math.max(2,Math.min(w,h)/140);
  int[] buf=new int[(rad*2+1)*(rad*2+1)];
  int c=0xff000000;
  for(int s=0;s<=16;s+=8){
   int n=0;
   for(int v=Math.max(0,Math.round(y)-rad);v<=Math.min(h-1,Math.round(y)+rad);v++)
    for(int u=Math.max(0,Math.round(x)-rad);u<=Math.min(w-1,Math.round(x)+rad);u++)
     buf[n++]=Ultra.ch(p[v*w+u],s);
   Arrays.sort(buf,0,n);c|=buf[n/2]<<s;
  }
  return c;
 }
 static String problem(int[] p){
  for(int i=51;i<54;i++)if(Cartoon.distance(p[i],p[LabSheet.left[i]])>44)
   return "Uneven lighting on the repeated "+names[LabSheet.left[i]]+" patch.";
  for(int i=6;i<51;i++){
   for(int s=0;s<=16;s+=8){
    int m=LabSheet.amount[i],a=Ultra.ch(p[LabSheet.left[i]],s),b=Ultra.ch(p[LabSheet.right[i]],s);
    if(Math.abs(((4-m)*a+m*b)/4-Ultra.ch(p[i],s))>68)
     return "Unreliable mixture in row "+(i/6+1)+", column "+(i%6+1)+".";
   }
  }
  return null;
 }
}
