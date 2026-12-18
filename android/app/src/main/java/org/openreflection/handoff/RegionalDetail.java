// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

final class RegionalDetail {
    static int gap(int a,int b){
        return Math.max(Math.abs((a>>16&255)-(b>>16&255)),
            Math.max(Math.abs((a>>8&255)-(b>>8&255)),Math.abs((a&255)-(b&255))));
    }

    // One range-gated cross pass. Never average across a chromatic boundary.
    static void prepare(int[] input,int[] src,int w,boolean anime){
        int[] offsets={-1,1,-w,w};
        for(int y=1;y<input.length/w-1;y++){
            FrameTools.checkpoint(y);
            for(int i=y*w+1;i<(y+1)*w-1;i++){
                int c=input[i],weight=anime?2:5;
                int r=(c>>16&255)*weight,g=(c>>8&255)*weight,b=(c&255)*weight;
                for(int offset:offsets){
                    int t=input[i+offset];
                    if(gap(t,c)>(anime?14:9))continue;
                    r+=t>>16&255;g+=t>>8&255;b+=t&255;weight++;
                }
                src[i]=Ultra.rgb((r+weight/2)/weight,(g+weight/2)/weight,(b+weight/2)/weight);
            }
        }
    }

    // Pool connected near-flat cel interiors. Bound drift from the starting
    // colour so a long gradient cannot collapse into a single flat fill.
    static void cells(int[] src,int w){
        boolean[] seen=new boolean[src.length];
        int[] queue=new int[src.length];
        int[] offsets={-1,1,-w,w};
        for(int start=0;start<src.length;start++){
            if(start%w==0)FrameTools.checkpoint(start/w);
            if(seen[start])continue;
            int n=1,r=0,g=0,b=0,c=src[start];
            seen[start]=true;queue[0]=start;
            for(int j=0;j<n;j++){
                if((j&16383)==0)FrameTools.checkpoint(0);
                int i=queue[j],t=src[i];
                r+=t>>16&255;g+=t>>8&255;b+=t&255;
                for(int d:offsets){
                    int k=i+d;
                    if(k<0||k>=src.length||seen[k]||d==1&&k%w==0||d==-1&&i%w==0)continue;
                    if(gap(c,src[k])<=4&&gap(t,src[k])<=3){
                        seen[k]=true;queue[n++]=k;
                    }
                }
            }
            if(n<16)continue;
            int mean=Ultra.rgb((r+n/2)/n,(g+n/2)/n,(b+n/2)/n);
            for(int j=0;j<n;j++)if(gap(src[queue[j]],mean)<=2)src[queue[j]]=mean;
        }
    }

    // A swap changes only windows containing exactly one of the two samples.
    // Score paired square windows ending/starting at the seam. Preserve ink counts.
    static void balance(int[] p,int[] src,byte[] raw,int w,int max){
        int h=p.length/w;
        for(int y=max;y<h-max;y++){
            FrameTools.checkpoint(y);
            for(int x=max+((y*3)&3);x<w-max;x+=4){
                int i=y*w+x,step=((x/4+y)&1)==0?1:w,across=step==1?w:1;
                int j=i+step,delta=Quality.luma(p[j])-Quality.luma(p[i]);
                if(Math.abs(delta)<32||gap(src[i],src[j])>2)continue;
                if(gap(src[i],src[i-step])>8||gap(src[j],src[j+step])>8)continue;
                if(gap(src[i],src[i-across])>8||gap(src[i],src[i+across])>8
                    ||gap(src[j],src[j-across])>8||gap(src[j],src[j+across])>8)continue;
                if((Cartoon.spread(src[i]>>16&255,src[i]>>8&255,src[i]&255)<20
                    ||Cartoon.spread(src[j]>>16&255,src[j]>>8&255,src[j]&255)<20)
                    &&Math.abs(delta)!=255)continue;
                double gain=0;
                for(int size=2;size<=max;size*=2){
                    int diff=0;
                    for(int a=-size/2;a<size/2;a++){
                        int left=i+a*across,right=j+a*across;
                        for(int b=0;b<size;b++,left-=step,right+=step){
                            diff+=Quality.luma(src[left])-Quality.luma(p[left])
                                -Quality.luma(src[right])+Quality.luma(p[right]);
                        }
                    }
                    gain+=delta*(diff-delta)/(double)(size*size);
                }
                if(gain<=0)continue;
                int tmp=p[i];p[i]=p[j];p[j]=tmp;
                int sa=(1-(i&1))*4,sb=(1-(j&1))*4;
                int mask=((raw[i/2]>>sa)^(raw[j/2]>>sb))&15;
                raw[i/2]^=mask<<sa;raw[j/2]^=mask<<sb;
            }
        }
    }
}
