package org.openreflection.handoff;
import java.util.*;

// Four ring centres describe a projective rectangle. The six solid anchors
// and repeated patches disambiguate orientation before any values are saved.
final class Finder {
 static final class Result {
  final float[] corners,points;
  final int[] colors;
  final String message;
  final int page; // -1 legacy, 0 standard V2, 1 professional supplement, 2 independent validation
  final int[] quality,confidence;
  Result(float[] c,float[] p,int[] samples,int page,int[] quality,int[] confidence,String message){
   corners=c.clone();points=p;colors=samples;this.page=page;this.quality=quality;this.confidence=confidence;this.message=message;
  }
  Result(float[] c,float[] p,int[] samples){
   corners=c.clone();points=p;page=-1;quality=confidence=new int[0];
   String issue=Recovery.solids(samples);
   if(issue!=null){colors=new int[0];message=issue;return;}
   String warn=samples.length==6?null:Recovery.problem(samples);
   colors=Arrays.copyOf(samples,warn==null&&samples.length==54?51:6);
   message=colors.length==51?"51 colours ready. Check the dots and swatches.":(warn==null?"":warn+" ")+"Six inks ready. Apply to use solid colours only.";
  }
 }
 static final class Map {
  final double a,b,c,d,e,f,g,h;
  Map(float[] xy){
   c=xy[0];f=xy[1];
   double u=xy[2]-xy[4],v=xy[6]-xy[4],r=xy[3]-xy[5],s=xy[7]-xy[5];
   double x=c-xy[2]+xy[4]-xy[6],y=f-xy[3]+xy[5]-xy[7],det=u*s-v*r;
   if(Math.abs(det)<1)throw new IllegalArgumentException();
   g=(x*s-y*v)/det;h=(u*y-r*x)/det;
   a=xy[2]*(1+g)-c;b=xy[6]*(1+h)-c;
   d=xy[3]*(1+g)-f;e=xy[7]*(1+h)-f;
  }
  void project(double u,double v,float[] dst,int i){
   double t=g*u+h*v+1;
   if(t<.15)throw new IllegalArgumentException();
   dst[i]=(float)((a*u+b*v+c)/t);dst[i+1]=(float)((d*u+e*v+f)/t);
  }
 }
 static Result sample(int[] pixels,int w,int h,float[] corners){
  Map map=new Map(corners);
  int[] patches=new int[54];float[] pts=new float[108],pt=new float[2];
  for(int i=0;i<54;i++){
   int red=0,green=0,blue=0,count=0;
   double u=(150+180*(i%6)-42)/1116.,v=(160+160*(i/6)-46)/1508.;
   map.project(u,v,pts,i*2);
   // Average a dense central window, leaving generous margins against glare
   // and small lens distortions. Count samples instead of assuming grid size.
   for(int y=-24;y<=24;y++)for(int x=-24;x<=24;x++){
    map.project(u+x*2.12/1116.,v+y*1.88/1508.,pt,0);
    int xx=Math.round(pt[0]),yy=Math.round(pt[1]);
    if(xx<0||yy<0||xx>=w||yy>=h)throw new IllegalArgumentException();
    int color=pixels[yy*w+xx];red+=color>>16&255;green+=color>>8&255;blue+=color&255;count++;
   }
   patches[i]=Ultra.rgb(red/count,green/count,blue/count);
  }
  return new Result(corners,pts,patches);
 }
 static Result align(int[] pixels,int w,int h,float[] corners){
  Result best=null;
  // Check the versioned corner IDs before interpreting any grid as legacy.
  for(int flip=0;flip<2;flip++)for(int turn=0;turn<4;turn++){
   float[] ordered=new float[8];
   for(int i=0;i<4;i++){int j=(turn+(flip==0?i:4-i))%4;ordered[i*2]=corners[j*2];ordered[i*2+1]=corners[j*2+1];}
   try{Map map=new Map(ordered);int page=CalibrationScan.page(map,pixels,w,h);
    if(page>=0)return CalibrationScan.sample(page,map,pixels,w,h,ordered);
   }catch(IllegalArgumentException ignored){}
  }
  for(int flip=0;flip<2;flip++)for(int turn=0;turn<4;turn++){
   float[] ordered=new float[8];
   for(int i=0;i<4;i++){
    int j=(turn+(flip==0?i:4-i))%4;
    ordered[i*2]=corners[j*2];ordered[i*2+1]=corners[j*2+1];
   }
   try{
    Result r=sample(pixels,w,h,ordered);
    if(r.colors.length==51)return r;
    if(best==null||r.colors.length>best.colors.length)best=r;
   }catch(IllegalArgumentException ignored){}
  }
  return best;
 }
 static final class Dot {
  float x,y,r;int score;
  Dot(float x,float y,float r,int score){this.x=x;this.y=y;this.r=r;this.score=score;}
 }
 static int ring(boolean[] dark,int w,int h,float x,float y,float rx,float ry){
  int hits=0;
  for(int k=0;k<16;k++){
   double theta=k*Math.PI/8;
   double dx=rx*Math.cos(theta),dy=ry*Math.sin(theta);
   boolean gap=false,outer=false,white=false;
   for(int j=6;j<=29;j++){
    int u=(int)Math.round(x+dx*j/10),v=(int)Math.round(y+dy*j/10);
    if(u<0||u>=w||v<0||v>=h)break;
    boolean black=dark[v*w+u];
    if(!gap){if(!black&&j>=7&&j<=14)gap=true;}
    else if(!outer){if(black&&j>=13&&j<=22)outer=true;}
    else if(!black&&j>=19){white=true;break;}
   }
   if(white)hits++;
  }
  return hits;
 }
 static Result find(int[] pixels,int w,int h){
  int size=w*h;
  if(w<120||h<120||size!=pixels.length)return null;
  int[] sum=new int[(w+1)*(h+1)],queue=new int[size];byte[] lum=new byte[size];
  for(int y=0;y<h;y++)for(int x=0,row=0;x<w;x++){
   int l=Quality.luma(pixels[y*w+x]);lum[y*w+x]=(byte)l;row+=l;
   sum[(y+1)*(w+1)+x+1]=row+sum[y*(w+1)+x+1];
  }
  boolean[] dark=new boolean[size],visited=new boolean[size];
  int radius=Math.max(9,Math.max(w,h)/43);
  for(int y=0;y<h;y++)for(int x=0;x<w;x++)
   dark[y*w+x]=(lum[y*w+x]&255)+13<Ultra.avg(sum,w,h,x,y,radius);
  ArrayList<Dot> dots=new ArrayList<>();
  int[] offsets={-1,1,-w,w};
  for(int seed=0;seed<size;seed++){
   if(!dark[seed]||visited[seed])continue;
   queue[0]=seed;visited[seed]=true;
   int tail=1,x0=w,x1=0,y0=h,y1=0;long sx=0,sy=0;
   for(int j=0;j<tail;j++){
    int i=queue[j],x=i%w,y=i/w;
    sx+=x;sy+=y;x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y);
    for(int offset:offsets){
     int z=i+offset;
     if(z>=0&&z<size&&!visited[z]&&dark[z]&&Math.abs(z%w-x)<=1){visited[z]=true;queue[tail++]=z;}
    }
   }
   int dx=x1-x0+1,dy=y1-y0+1;
   if(dx<5||dy<5||dx>2*dy||dy>2*dx||Math.max(dx,dy)>Math.max(w,h)/30||tail<.54*dx*dy||tail>.96*dx*dy)continue;
   float x=(float)sx/tail,y=(float)sy/tail;
   int score=ring(dark,w,h,x,y,dx*.5f,dy*.5f);
   if(score>=11)dots.add(new Dot(x,y,(dx+dy)/4f,score));
  }
  // Pigment fields can create large circular-looking connected components.
  // Prefer the expected fiducial scale rather than rewarding large blobs.
  double expected=Math.max(w,h)/115.;
  dots.sort((a,b)->Double.compare(b.score-3*Math.abs(Math.log(b.r/expected)),
                                  a.score-3*Math.abs(Math.log(a.r/expected))));
  int n=Math.min(16,dots.size());
  Result fallback=null;int attempts=0;
  TreeMap<Double,float[]> candidates=new TreeMap<>();
  for(int i=0;i<n;i++)for(int j=i+1;j<n;j++)for(int k=j+1;k<n;k++)for(int l=k+1;l<n;l++){
   Dot[] group={dots.get(i),dots.get(j),dots.get(k),dots.get(l)};
   float mx=0,my=0,min=999,max=0;
   for(Dot dot:group){mx+=dot.x/4;my+=dot.y/4;min=Math.min(min,dot.r);max=Math.max(max,dot.r);}
   if(max>2.5f*min)continue;
   final float cx=mx,cy=my;
   Arrays.sort(group,Comparator.comparingDouble(z->Math.atan2(z.y-cy,z.x-cx)));
   boolean valid=true;double cost=0;
   for(int z=0;z<4;z++){
    Dot a=group[z],b=group[(z+1)%4],c=group[(z+2)%4];
    double len=Math.hypot(b.x-a.x,b.y-a.y)/(a.r+b.r);
    cost+=Math.min(Math.abs(len-37.2),Math.abs(len-50.27))+(16-a.score);
    if(len<18||len>86||(b.x-a.x)*(c.y-b.y)-(b.y-a.y)*(c.x-b.x)<1)valid=false;
   }
   if(!valid)continue;
   float[] corners=new float[8];
   for(int z=0;z<4;z++){corners[2*z]=group[z].x;corners[2*z+1]=group[z].y;}
   double diag=Math.hypot(corners[0]+corners[4]-corners[2]-corners[6],corners[1]+corners[5]-corners[3]-corners[7]);
   double rank=cost+diag/max;
   while(candidates.containsKey(rank))rank=Math.nextUp(rank);
   candidates.put(rank,corners);
  }
  for(float[] corners:candidates.values()){
   Result result=align(pixels,w,h,corners);
   if(result!=null&&(result.page>=0||result.colors.length==51))return result;
   if(result!=null&&result.colors.length>=6&&(fallback==null||result.colors.length>fallback.colors.length))fallback=result;
   if(++attempts>=6)return fallback;
  }
  return fallback;
 }
}
