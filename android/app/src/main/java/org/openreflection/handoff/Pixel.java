package org.openreflection.handoff;
final class Pixel {
 static final String[] filters={"Natural","Vivid","Amber","Cool","Pastel","Noir","Sepia","Pop","Twilight","Ink","Gallery"};
 static int filter(int c,int f){
  int r=c>>16&255,g=c>>8&255,b=c&255,l=(54*r+183*g+19*b)>>8;
  switch(f){
   case 1:return Render.adjust(c,142,112,0);
   case 2:r+=27;g+=6;b-=22;break;
   case 3:r-=18;g+=5;b+=26;break;
   case 4:r=r*3/4+64;g=g*3/4+60;b=b*3/4+67;break;
   case 5:r=g=b=(l-128)*13/10+128;break;
   case 6:r=l*115/100+13;g=l*95/100+9;b=l*74/100;break;
   case 7:r=(r+32)/64*64;g=(g+32)/64*64;b=(b+32)/64*64;break;
   case 8:r=r*9/10+24;g=g*4/5;b=b*9/10+47;break;
   case 9:r=g=b=l>137?255:0;break;
   case 10:
    // Aged canvas: blend towards grey and compress each channel into a
    // warm range. A shallow midtone curve keeps the highlights distinct.
    int mid=(l*(255-l)+1024)>>11;
    r=6+((215*r+34*l+128)>>8)+mid;
    g=5+((209*g+33*l+128)>>8)+mid/2;
    b=4+((195*b+31*l+128)>>8)-mid/2;
    break;
  }
  return 0xff000000|Render.clip(r)<<16|Render.clip(g)<<8|Render.clip(b);
 }
 // Each intermediate swatch selects a repeating 4x4 tile of E13 inks.
 static final int[] swatch={0x000000,0xffffff,0x19197d,0x4242bd,0x008080,0x00bfbf,0x800080,0xff80ff,0x800000,0xff0000,0xff8040,0xffc080,0xffff00,0x008000,0x00ff00,0x808080};
 static final String[] tiles={"0","1","00004441","4441","4455","44551111","3434","44331111","03","3","33332211","32221111","2","05","5","01"};
 static final int[] order={0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5};
 static int lum(int c){return (54*(c>>16&255)+183*(c>>8&255)+19*(c&255))>>8;}
 static void pc(int[] p,int block,int strength){
  int stride=FrameTools.width(p),w=stride/block,h=p.length/stride/block;int[] reduced=new int[w*h];
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int r=0,g=0,b=0,n=block*block;
   for(int j=0;j<block;j++)for(int k=0;k<block;k++){
    int c=p[(y*block+j)*stride+x*block+k];r+=c>>16&255;g+=c>>8&255;b+=c&255;
   }
   reduced[y*w+x]=(r/n<<16)|(g/n<<8)|b/n;
  }
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   int i=y*w+x,c=reduced[i],l=lum(c);
   int edge=Math.max(x==0?0:lum(reduced[i-1])-l,y==0?0:lum(reduced[i-w])-l);
   int rank=order[(y%4)*4+x%4],off=(2*rank-15)*strength/40;
   int best=Integer.MAX_VALUE,idx=0;
   for(int j=0;j<swatch.length;j++){
    int v=swatch[j],r=(c>>16&255)+off-(v>>16&255),g=(c>>8&255)+off-(v>>8&255),b=(c&255)+off-(v&255);
    int score=2*r*r+3*g*g+2*b*b;
    if(score<best){best=score;idx=j;}
   }
   if(edge>48&&l<160)idx=0;
   String tile=tiles[idx];
   for(int j=0;j<block;j++)for(int k=0;k<block;k++){
    int xx=x*block+k,yy=y*block+j,at=order[(yy%4)*4+xx%4];
    int ink=tile.charAt(at*tile.length()/16)-48;
    p[yy*stride+xx]=Photo.palette[ink];
   }
  }
 }
 static float clamp(float v,float l,float h){return Math.max(l,Math.min(v,h));}
 static float center(float v,float size,float viewport){
  float half=size/2;return clamp(v,Math.min(half,viewport-half),Math.max(half,viewport-half));
 }
}
