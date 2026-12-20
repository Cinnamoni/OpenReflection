package org.openreflection.handoff;

// Ostromoukhov & Hersch, Multi-Color and Artistic Dithering (1999).
// The six RGB vertices form four tetrahedra sharing the K-W diagonal.
// The remaining edges are R-Y, G-Y, R-B and G-B.
final class Tetrahedral {
 static final int MODE=38;
 static final int[] order={0,4,3,5,2,1};

 // Barycentric coordinates in units of 1/255, indexed like Photo.palette.
 static void separate(int rgb,int[] weights){
  int r=rgb>>16&255,g=rgb>>8&255,b=rgb&255;
  int low=Math.min(r,g),white=Math.min(low,b);
  int yellow=low-white,blue=b-white,primary=Math.abs(r-g);
  int available=255-white-yellow;
  // For missing cyan/magenta corners, keep the neutral component and
  // scale the two chromatic weights together onto the hull boundary.
  if(blue+primary>available){
   primary=(primary*available+(blue+primary)/2)/(blue+primary);
   blue=available-primary;
  }
  weights[0]=available-blue-primary;
  weights[1]=white;
  weights[2]=yellow;
  weights[3]=r>g?primary:0;
  weights[4]=blue;
  weights[5]=g>r?primary:0;
 }

 static int ink(int[] weights,int rank,int strength){
  int dominant=0;
  if(strength<100)for(int j=1;j<6;j++)if(weights[j]>weights[dominant])dominant=j;
  int threshold=(2*rank+1)*25500;
  int end=0;
  for(int k:order){
   end+=weights[k]*strength;
   if(k==dominant)end+=255*(100-strength);
   if(end*512>threshold)return k;
  }
  return 1;
 }
 // Keep the four-ink limit. Fold small interpolation tails into the
 // nearest retained pigment in paper-relative RGB.
 static void limit(int[] weights){
  int count=0;
  for(int value:weights)if(value>0)count++;
  while(count-->4){
   int least=-1;
   for(int i=0;i<6;i++)if(weights[i]>0&&(least<0||weights[i]<weights[least]))least=i;
   int best=Integer.MAX_VALUE,nearest=-1;
   for(int i=0;i<6;i++)if(i!=least&&weights[i]>0){
    int distance=Cartoon.distance(InkModel.inks()[i],InkModel.inks()[least]);
    if(distance<best){nearest=i;best=distance;}
   }
   weights[nearest]+=weights[least];weights[least]=0;
  }
 }
 static byte[] raster(int[] pixels,int strength){
  return raster(pixels,strength,false);
 }
 static byte[] raster(int[] pixels,int strength,boolean eight){
  int w=FrameTools.width(pixels);
  int[] weights=new int[6];
  byte[] packed=new byte[pixels.length/2];
  for(int i=0;i<pixels.length;i++){
   InkModel.separate(pixels[i],weights);
   if(!eight)limit(weights);
   int rank=eight?4*Render.bayer[(i/w&7)*8+(i%w&7)]+2:ScreenTone.rank(i%w,i/w);
   int k=ink(weights,rank,strength);
   pixels[i]=Photo.palette[k];
   packed[i/2]|=(byte)(Photo.codes[k]<<((i&1)==0?4:0));
  }
  return packed;
 }
}
