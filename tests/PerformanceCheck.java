// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.concurrent.CancellationException;

final class PerformanceCheck {
    static void check(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
    static double ms(long start){return (System.nanoTime()-start)/1e6;}
    static String key(String type,int[] samples,Panel base){return CalibrationCache.key(type,samples,base.contentIdentity());}
    static Panel calibration()throws Exception{
        File dir=Files.createTempDirectory("calibration-cache").toFile();
        try{
            int[] samples=MeasuredEngineCheck.samples(96);
            CalibrationCache cache=new CalibrationCache(dir);
            long t=System.nanoTime();Panel cold=cache.cameraTable(samples);double coldMs=ms(t);
            String key=key("camera",samples,Prism.base());
            String modelKey=key("pigment",samples,Prism.base());
            byte[] coefficients=cache.read(modelKey);
            check(Arrays.equals(coefficients,PigmentModel.of(samples).cacheBytes()),"Fitted model missing");
            for(int i=1;i<=3;i++){int[] other=samples.clone();other[9]^=i;PigmentModel.of(other);}
            check(Arrays.equals(coefficients,PigmentModel.of(samples,cache).cacheBytes()),"Restored model changed coefficients");
            // A fresh cache instance, with a producer that must never be called.
            CalibrationCache warmCache=new CalibrationCache(dir);
            t=System.nanoTime();
            Panel warm=warmCache.panel(key,null,()->{throw new AssertionError("Unexpected cache rebuild");});
            double warmMs=ms(t);
            check(Arrays.equals(cold.cacheBytes(),warm.cacheBytes()),"Cached camera grid changed");
            byte[] payload=cache.read(key);
            byte[] corrupt=Files.readAllBytes(cache.file(key).toPath());corrupt[45]^=1;
            Files.write(cache.file(key).toPath(),corrupt);
            check(warmCache.read(key)==null,"Corruption accepted");
            check(Arrays.equals(warmCache.panel(key,null,()->cold).cacheBytes(),payload),"Corrupt cache recovery changed grid");
            int[] modified=samples.clone();modified[8]^=1;
            check(warmCache.read(key("camera",modified,Prism.base()))==null,"Measurements failed to invalidate");
            check(warmCache.read(key("camera",samples,cold))==null,"Parent failed to invalidate");
            DerivedTableBank bank=new DerivedTableBank(samples,null,null,cache);
            Panel adaptive=bank.bank(6,false).panels[6];
            Panel restored=new DerivedTableBank(samples,null,null,warmCache).bank(6,false).panels[6];
            check(Arrays.equals(adaptive.cacheBytes(),restored.cacheBytes()),"Adaptive cache changed pixels");
            check(restored.styles[0].contentIdentity().equals(cold.contentIdentity()),"Adaptive cache lost parent");
            for(int i=0;i<55;i++)cache.write(key("test-"+i,null,cold),new byte[]{1,2,3});
            check(Objects.requireNonNull(cache.dir.listFiles()).length<=48,"Cache count bound");
            System.out.printf(Locale.ROOT,"Camera LUT cold %.1f ms; warm disk %.1f ms%n",coldMs,warmMs);
            return cold;
        }finally{
            try(var paths=Files.walk(dir.toPath())){for(Path p:paths.sorted(Comparator.reverseOrder()).toArray(Path[]::new))Files.deleteIfExists(p);}
        }
    }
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
        int[] samples=MeasuredEngineCheck.samples(96);
        for(int w:new int[]{150,300,600,1200}){
            for(boolean patterned:new boolean[]{false,true}){
                byte[] raw=raster(w,patterned);
                for(int[] inks:new int[][]{Studio.PAPER,samples}){
                    for(int distance:new int[]{0,1,2,3}){
                        boolean ringlet=patterned;
                        int lamp=distance%4;
                        int[] old=PreviewReference.render(raw,inks,w,lamp,distance,ringlet);
                        int[] now=PanelPreview.render(raw,inks,w,lamp,distance,ringlet);
                        check(Arrays.equals(old,now),"Proof mismatch "+w+" "+inks.length+" "+distance+" "+ringlet);
                    }
                }
            }
        }
        byte[] raw=raster(600,true);PanelPreview.Memo memo=new PanelPreview.Memo();
        long t=System.nanoTime();int[] old=PreviewReference.render(raw,samples,600,1,3,true);double oldMs=ms(t);
        t=System.nanoTime();int[] now=PanelPreview.render(raw,samples,600,1,3,true,memo);double newMs=ms(t);
        check(Arrays.equals(old,now),"Measured proof changed");
        t=System.nanoTime();int[] relit=PanelPreview.render(raw,samples,600,2,3,true,memo);double lampMs=ms(t);
        check(memo.proofHit&&memo.baseHit,"Lighting did not reuse mixture");
        check(Arrays.equals(relit,PreviewReference.render(raw,samples,600,2,3,true)),"Cached lighting changed");
        PanelPreview.render(raw,samples,600,2,2,true,memo);
        check(memo.baseHit&&!memo.proofHit,"Distance cache incorrect");
        PanelPreview.render(raw.clone(),samples,600,2,2,true,memo);
        check(!memo.baseHit&&!memo.proofHit,"New raster did not invalidate");
        System.out.printf(Locale.ROOT,"Measured 600×800 proof old %.1f ms; optimized %.1f ms; cached light %.1f ms%n",oldMs,newMs,lampMs);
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
        int p=19+3*((LO[r]<<12)+(LO[g]<<6)+LO[b]);
        int dx=WIDTH[r],dy=WIDTH[g],dz=WIDTH[b],den=dx*dy*dz,x=OFF[r],y=OFF[g],z=OFF[b],out=0xff000000;
        for(int k=0;k<3;k++){
            int a=plane(data,p+k,y,dy,z,dz),bb=plane(data,p+k+12288,y,dy,z,dz);
            out|=((a*(dx-x)+bb*x+den/2)/den)<<(16-8*k);
        }
        return out;
    }
    static volatile long sink;
    static void interpolate(Panel p){
        byte[] data=p.cacheBytes();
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
        Panel p=calibration();proof();interpolate(p);coarse();
        System.out.println("Persistent calibration cache, full RGB LUT equivalence, proof equivalence, bounded workers and 150px screening passed");
    }
}
