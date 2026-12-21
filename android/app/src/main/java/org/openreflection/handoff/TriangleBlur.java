// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Exact triangular convolution using sliding sums. Three channels occupy
 *  independent 16-bit lanes; radius <= 5 keeps every intermediate < 65536. */
final class TriangleBlur {
    private static long expand(int c,int bits,int mask){
        return ((long)(c>>>(2*bits)&mask)<<32)|((long)(c>>>bits&mask)<<16)|(c&mask);
    }
    static void apply(int[] from,int[] to,int width,int radius,int step,int bits,boolean round){
        if(radius<1||radius>5||bits!=8&&bits!=10)throw new IllegalArgumentException();
        int height=from.length/width,lines=step==1?height:width,limit=step==1?width:height;
        int mask=(1<<bits)-1,alpha=bits==8?0xff000000:0;
        RenderWorkers.ranges(lines,from.length,(start,end)->{
          for(int line=start;line<end;line++){
            FrameTools.checkpoint(line);
            int base=step==1?line*width:line;
            long sum=0,left=expand(from[base],bits,mask),right=0;
            int norm=0,ln=1,rn=0;
            for(int j=0;j<=radius&&j<limit;j++){
                int weight=radius+1-j;sum+=weight*expand(from[base+j*step],bits,mask);norm+=weight;
            }
            for(int j=1;j<=radius+1&&j<limit;j++){right+=expand(from[base+j*step],bits,mask);rn++;}
            for(int x=0;x<limit;x++){
                int carry=round?norm/2:0;
                int r=((int)(sum>>>32&65535)+carry)/norm;
                int g=((int)(sum>>>16&65535)+carry)/norm;
                int b=((int)(sum&65535)+carry)/norm;
                to[base+x*step]=alpha|r<<(2*bits)|g<<bits|b;
                if(x+1==limit)break;
                sum=sum+right-left;norm+=rn-ln;
                long next=expand(from[base+(x+1)*step],bits,mask);
                left+=next;ln++;
                if(x>=radius){left-=expand(from[base+(x-radius)*step],bits,mask);ln--;}
                // Add before subtracting so packed lanes never borrow.
                if(x+radius+2<limit){right+=expand(from[base+(x+radius+2)*step],bits,mask);rn++;}
                right-=next;rn--;
            }
          }
        });
    }
}
