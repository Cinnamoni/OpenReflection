package org.openreflection.handoff;

final class ExtraDither {
 static final int GRADIENT=20,POCKET=21,LINES=22,ROSE=23,TRUCHET=24;
 static final String[] names={"Gradient","Pocket 1-bit","Diagonal","Rosette","Truchet"};
 static final String[] hints={"Guide error along contours to protect colour boundaries.","Chunky black and white pixels with four-by-four shading. Uses calibrated brightness.","Engraved lines angled across the picture.","Overlapping circular screens like a printed rosette.","Interlocking quarter-circle tiles with curved shading."};
 static final int[] colour={-1,Tetrahedral.MODE,35,36,37,25,26,27,28,29,30,31,32,33,34,20,21,22,23,24,11,12,13,5,19,17,18,4,9,0,1,2,3};
 static final int[] mono={-1,35,36,37,25,26,27,30,31,33,34,20,21,22,23,24,5,19,17,18};
 static boolean valid(int m){return m>=GRADIENT&&m<=TRUCHET;}
 static final int[] rose=new int[256],arc=new int[256];
 static {
  // Rank the samples to keep each screen's coverage linear with tone.
  double[] a=new double[256],b=new double[256];
  for(int i=0;i<256;i++){
   double x=(i%16+.5)/16,y=(i/16+.5)/16;
   a[i]=Math.cos(2*Math.PI*(x+2*y))+Math.cos(2*Math.PI*(2*x-y))
       +.65*(Math.cos(4*Math.PI*x)+Math.cos(4*Math.PI*y));
   b[i]=Math.abs(Math.min(Math.hypot(x,y),Math.hypot(1-x,1-y))-.5);
  }
  rank(a,rose);rank(b,arc);
 }
 static void rank(double[] field,int[] ranks){
  for(int i=0;i <field.length;i++)for(int j=0;j <field.length;j++)
   if(field[j]<field[i]||field[j]==field[i]&&j<i)ranks[i]++;
 }
 static int threshold(int mode,int x,int y){
  int u=x&15,v=y&15;
  if(mode==LINES)return (((x+y)&7)*32)+((x+3*(y>>3))&31);
  if(mode==ROSE)return rose[v*16+u];
  if(Texture.hash(x>>4,y>>4)<0)u=15-u;
  return arc[v*16+u];
 }
 static byte[] pack(int[] p,byte[] ids){
  byte[] raw=new byte[p.length/2];
  for(int i=0;i<p.length;i++){
   int id=ids[i];p[i]=Photo.palette[id];
   raw[i/2]|=(byte)(Photo.codes[id]<<((i&1)==0?4:0));
  }
  return raw;
 }
 static byte[] pocket(int[] p,int strength){
  int w=FrameTools.width(p),h=p.length/w,s=w==120?2:3;
  byte[] ids=new byte[p.length];
  for(int y=0;y<h;y+=s)for(int x=0;x<w;x+=s){
   int endX=Math.min(w,x+s),endY=Math.min(h,y+s),sum=0,min=255,max=0,count=0,dark=0;
   for(int j=y;j<endY;j++)for(int i=x;i<endX;i++){
    int l=Quality.luma(p[j*w+i]);sum+=l;count++;min=Math.min(min,l);max=Math.max(max,l);
    if(l<48)dark++;
   }
   int l=sum/count;
   if(max-min>140&&dark*3>=count)l=Math.min(l,45);
   int value=Render.clip(128+(l-128)*133/100);
   int rank=Render.bayer[((y/s)&3)*8+((x/s)&3)]>>2;
   int threshold=128+(rank*16+8-128)*strength/100;
   byte id=(byte)(value>=threshold?1:0);
   for(int j=y;j<endY;j++)for(int i=x;i<endX;i++)ids[j*w+i]=id;
  }
  return pack(p,ids);
 }
 static byte[] gradient(int[] p,int strength,int edge,boolean bw){
  int w=FrameTools.width(p),h=p.length/w;
  byte[] ids=new byte[p.length];
  float[] cur=new float[w*3],next=cur.clone(),rgb=new float[3],weights=new float[4];
  int[] k=Render.kernels[0],rounded=new int[3];
  for(int y=0;y<h;y++){
   FrameTools.checkpoint(y);
   int dir=(y&1)==0?1:-1;
   for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
    int i=y*w+x,c=p[i],l=Quality.luma(c);
    int gx=Quality.luma(x+1<w?p[i+1]:c)-Quality.luma(x>0?p[i-1]:c);
    int gy=Quality.luma(y+1<h?p[i+w]:c)-Quality.luma(y>0?p[i-w]:c);
    float best=Float.MAX_VALUE;int id=0;
    for(int a=0;a<3;a++)rgb[a]=Math.max(0,Math.min(255,(bw?l:c>>(16-8*a)&255)+cur[x*3+a]));
    for(int j=0;j<(bw?2:6);j++){
     int ink=Photo.palette[j];float r=rgb[0]-(ink>>16&255),g=rgb[1]-(ink>>8&255),b=rgb[2]-(ink&255);
     float score=3*r*r+4*g*g+2*b*b;
     if(score<best){best=score;id=j;}
    }
    if(!bw){
     for(int a=0;a<3;a++)rounded[a]=Math.round(rgb[a]);
     id=SpectraRange.constrain(c,rounded,id);
     if((c&255)==(c>>8&255)&&(c&255)==(c>>16&255))java.util.Arrays.fill(rgb,rounded[0]);
    }
    ids[i]=(byte)id;
    if(strength==0)continue;
    float total=0;
    for(int j=0;j<4;j++){
     int dx=dir*k[3*j],dy=k[3*j+1];weights[j]=0;
     if(x+dx<0||x+dx>=w||y+dy>=h)continue;
     int neighbor=p[i+dx+w*dy];
     // A large gradient projection means crossing an edge. Prefer its tangent.
     float crossing=Math.abs(gx*dx+gy*dy)*(dx*dy==0?1f:.7071f);
     float gate=Quality.gate(c,neighbor,edge)/100f;
     weights[j]=k[j*3+2]*gate/(1+crossing/38f);
     total+=weights[j];
    }
    // Let error decay at isolated boundaries instead of forcing it across.
    float gain=strength/(100f*Math.max(6f,total));
    for(int j=0;j<4;j++)if(weights[j]>0){
     int at=(x+dir*k[3*j])*3;float[] row=j==0?cur:next;
     for(int a=0;a<3;a++)row[at+a]+=(rgb[a]-(Photo.palette[id]>>(16-8*a)&255))*weights[j]*gain;
    }
   }
   float[] temp=cur;cur=next;next=temp;java.util.Arrays.fill(next,0);
  }
  return pack(p,ids);
 }
}
