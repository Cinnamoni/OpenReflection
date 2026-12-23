// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.*;
import java.util.concurrent.CancellationException;

final class PerformanceCheck {
    static void check(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
    static double ms(long start){return (System.nanoTime()-start)/1e6;}
    static byte[] raster(int w,boolean structured){
        byte[] raw=new byte[w*(w*4/3)/2];Random random=new Random(731);
        for(int i=0;i<raw.length;i++){
            int a=structured?(i/w/7+i%w/18)%6:random.nextInt(6);
            int b=structured?(a+1)%6:random.nextInt(6);
            raw[i]=(byte)(Photo.codes[a]<<4|Photo.codes[b]);
        }
        return raw;
    }
    static void proof(){

        for(int w:new int[]{150,300,600,1200}){
            for(boolean patterned:new boolean[]{false,true}){
                byte[] raw=raster(w,patterned);
                for(int[] inks:new int[][]{Studio.PAPER,Photo.palette}){
                    for(int distance:new int[]{0,1,2,3}){
                        boolean ringlet=patterned;
                        int lamp=distance%4;
                        int[] old=Studio.unpack(raw,Arrays.copyOf(inks,6));
                        LocalEditsReference.simulate(old,w,lamp,distance,ringlet);
                        int[] now=Studio.unpack(raw,inks);
                        LocalEdits.simulate(now,w,lamp,distance,ringlet);
                        check(Arrays.equals(old,now),"Legacy proof mismatch");
                        int[] fast=Studio.unpack(raw,LocalEdits.lightPalette(inks,lamp));
                        if(distance!=0)LocalEdits.simulate(fast,w,0,distance,ringlet);
                        check(Arrays.equals(old,fast),"Palette-lit proof mismatch at "+w+" lamp "+lamp+" distance "+distance);
                    }
                }
            }
        }
    }
    // Previously used per-channel integer interpolation, on the original raw grid.
    static final int[] LO=new int[256],OFF=new int[256],WIDTH=new int[256];
    static {
        for(int v=0;v<256;v++){int lo=Math.min(62,((v+1)*63-1)/255);LO[v]=lo;OFF[v]=v-lo*255/63;WIDTH[v]=(lo+1)*255/63-lo*255/63;}
    }
    static int plane(byte[] data,int p,int y,int dy,int z,int dz){
        int a=(data[p]&255)*(dz-z)+(data[p+3]&255)*z;
        int b=(data[p+192]&255)*(dz-z)+(data[p+195]&255)*z;
        return a*(dy-y)+b*y;
    }
    static int oldMap(byte[] data,int c){
        int r=c>>16&255,g=c>>8&255,b=c&255;
        int p=50+3*((LO[r]<<12)+(LO[g]<<6)+LO[b]);
        int dx=WIDTH[r],dy=WIDTH[g],dz=WIDTH[b],den=dx*dy*dz,x=OFF[r],y=OFF[g],z=OFF[b],out=0xff000000;
        for(int k=0;k<3;k++){
            int a=plane(data,p+k,y,dy,z,dz),bb=plane(data,p+k+12288,y,dy,z,dz);
            out|=((a*(dx-x)+bb*x+den/2)/den)<<(16-8*k);
        }
        return out;
    }
    static volatile long sink;
    static void interpolate(){
        byte[] data=new byte[50+4*262144];
        new Random(738).nextBytes(data);
        Arrays.fill(data,50+3*262144,data.length,(byte)0);
        Panel p=Panel.fromEI41(data).importedGrid();
        // Every possible RGB input compared to the previous exact implementation.
        for(int c=0;c<1<<24;c++)if(p.mapped(c)!=oldMap(data,c))throw new AssertionError("LUT mismatch at "+c);
        Random r=new Random(12);int[] src=new int[1200*1600];
        for(int i=0;i<src.length;i++)src[i]=0xff000000|r.nextInt(1<<24);
        int[] actual=src.clone(),expected=src.clone();
        for(int i=0;i<src.length;i++)expected[i]=oldMap(data,src[i]);
        Look.applyTable(actual,p);check(Arrays.equals(actual,expected),"Parallel LUT changed output");
        double a=Double.MAX_VALUE,b=Double.MAX_VALUE;
        for(int pass=0;pass<4;pass++){
            long t=System.nanoTime(),sum=0;for(int c:src)sum+=oldMap(data,c);a=Math.min(a,ms(t));sink=sum;
            t=System.nanoTime();sum=0;for(int c:src)sum+=p.mapped(c);b=Math.min(b,ms(t));sink=sum;
        }
        System.out.printf(Locale.ROOT,"1.92M exact LUT samples (single caller) old %.1f ms; packed %.1f ms%n",a,b);
        int[] work=new int[1200*1600];
        RenderWorkers.rows(1200,1600,y->{for(int x=0;x<1200;x++)work[y*1200+x]=y*1200+x;});
        for(int i=0;i<work.length;i++)check(work[i]==i,"Parallel range missed pixel");
        FrameTools.superseded.set(()->true);
        try{
            RenderWorkers.rows(1200,1600,y->{throw new AssertionError("Cancelled work started");});
            throw new AssertionError("Cancellation lost");
        }catch(CancellationException expectedCancel){}finally{FrameTools.superseded.remove();}
    }
    static void coarse(){
        int[] pixels=new int[150*200];
        for(int i=0;i<pixels.length;i++)pixels[i]=0xff000000|(i*733&0xffffff);
        check(FrameTools.width(pixels)==150,"Incorrect draft width");
        Look look=new Look();Look.frameDefault(look,true);look.auto=false;
        for(int mode:new int[]{Look.REGIONAL,Look.GRADIENTS,Look.ORDERED,Serpentine.FIRST}){
            look.mode=mode;
            byte[] raw=look.renderColor(pixels.clone(),new Panel[]{Prism.base()},Studio.PAPER);
            check(raw.length==pixels.length/2,"Coarse render size");
        }
    }
    public static void main(String[] args)throws Exception{
        proof();interpolate();coarse();
        System.out.println("Full RGB LUT equivalence, proof equivalence, bounded workers and 150px screening passed");
    }
}
