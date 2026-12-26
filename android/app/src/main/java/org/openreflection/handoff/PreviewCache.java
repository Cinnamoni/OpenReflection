package org.openreflection.handoff;

import java.util.Arrays;

// Each render lane owns one cache. Invalidate downstream entries on a new crop.
final class PreviewCache {
    final RasterMemo memo;
    final CommonPrepMemo common=new CommonPrepMemo();
    final SkipperFallbackMemo skipper=new SkipperFallbackMemo();
    PreviewCache(){this(2880000);}
    PreviewCache(int budget){this(budget,16);}
    PreviewCache(int budget,int entries){this(budget,entries,true);}
    final boolean keepPrepared;
    PreviewCache(int budget,int entries,boolean keepPrepared){
        memo=new RasterMemo(budget,entries);this.keepPrepared=keepPrepared;
    }
    String geometry,preparedKey;
    int[] pixels,prepared;
    private byte[] sourceKey;
    byte[] sourceKey(){
        if(sourceKey==null)sourceKey=RenderDisk.pixelKey(pixels);
        return sourceKey;
    }
    boolean hit;
    // Serial lane ownership. Processing ends before unpack overwrites this buffer.
    private volatile java.lang.ref.SoftReference<int[]> scratch;
    int[] work(int size){
        java.lang.ref.SoftReference<int[]> ref=scratch;
        int[] buffer=ref==null?null:ref.get();
        if(buffer==null||buffer.length!=size){
            buffer=new int[size];scratch=new java.lang.ref.SoftReference<>(buffer);
        }
        return buffer;
    }
    int[] copy(int[] source){
        int[] dest=work(source.length);
        System.arraycopy(source,0,dest,0,source.length);
        return dest;
    }
    final LocalEdits.MaskCache localMask=new LocalEdits.MaskCache();
    private java.lang.ref.SoftReference<int[]> blur;
    int[] blurWork(int size){
        int[] buffer=blur==null?null:blur.get();
        if(buffer==null||buffer.length!=size){
            buffer=new int[size];blur=new java.lang.ref.SoftReference<>(buffer);
        }
        return buffer;
    }
    final AutoSourceMemo auto=new AutoSourceMemo();
    void releaseScratch(){scratch=null;common.clear();skipper.clear();auto.clear();}
    // Only the owning lane may drop crop/prepared arrays. Memory callbacks
    // and session changes enqueue this operation after any active render.
    void discardBuffers(){
        geometry=null;pixels=null;preparedKey=null;prepared=null;hit=false;releaseScratch();blur=null;localMask.clear();
    }
    void forgetSource(){discardBuffers();memo.clear();}
    String key(Look v,boolean correct,int[] paper){
        return Arrays.asList(v.profile,v.pc,v.filter,v.sat,v.contrast,v.bright,
            Arrays.toString(v.bands),Arrays.toString(v.mixer),v.sharp,v.clarity,v.texture,v.textureAmount,
            v.ev,v.curve,v.range,v.wr,v.wg,v.wb,v.lightCurve,correct,Arrays.toString(paper)).toString();
    }
    void update(String key,int[] next){
        sourceKey=null;geometry=key;pixels=next;prepared=null;preparedKey=null;common.clear();skipper.clear();auto.clear();
    }
}
