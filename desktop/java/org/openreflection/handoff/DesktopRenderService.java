// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.content.*;
import java.io.*;
import java.util.*;
import java.util.concurrent.*;
import java.util.function.*;

/** Read-only artwork snapshots, saved thumbnails and pigment inspection. */
final class DesktopRenderService {
    private final ExecutorService proofs=new ThreadPoolExecutor(1,1,0,TimeUnit.MILLISECONDS,
        new ArrayBlockingQueue<>(2),new ThreadPoolExecutor.CallerRunsPolicy());
    // The caller owns command ordering and supplies an immutable raster and
    // palette. Complete exactly once, including cancellation and encoder failure.
    void encodeAsync(byte[] packed,int[] inks,BooleanSupplier cancelled,BiConsumer<byte[],Throwable> complete){
        proofs.execute(()->{
            byte[] png=null;
            try{
                if(!cancelled.getAsBoolean())png=encoder.encode(Studio.preview(packed,inks),Photo.W,Photo.H);
            }catch(Exception|OutOfMemoryError error){
                complete.accept(null,error);
                return;
            }
            complete.accept(png,null);
        });
    }
    void close(){proofs.shutdownNow();}

    private final DesktopArtworkCache artwork;
    private final SharedPreferences preferences;
    @FunctionalInterface interface ProofEncoder { byte[] encode(int[] pixels,int width,int height); }
    private final ProofEncoder encoder;
    DesktopRenderService(DesktopArtworkCache artwork,SharedPreferences preferences,ProofEncoder encoder){
        this.encoder=encoder;
        this.artwork=artwork;this.preferences=preferences;
    }
    // Count wire nibbles rather than the simulated RGB proof. Photo.codes
    // supplies the shared black, white, yellow, red, blue, green order.
    static int[] proofPigmentCounts(byte[] raw){
        if(raw.length!=Studio.SIZE)throw new IllegalArgumentException("Invalid proof size");
        int[] byCode=new int[16];
        for(byte packed:raw){byCode[(packed>>>4)&15]++;byCode[packed&15]++;}
        int[] counts=new int[Photo.codes.length];
        int total=0;
        for(int i=0;i<counts.length;i++){counts[i]=byCode[Photo.codes[i]];total+=counts[i];}
        if(total!=Photo.W*Photo.H)throw new IllegalStateException("Unknown pigment code");
        return counts;
    }

    // Decode the exact approved wire indices. This is inspection-only and
    // deliberately independent of the simulated display RGB palette.
    static byte[] proofPigmentIndices(byte[] raw){
        if(raw.length!=Studio.SIZE)throw new IllegalArgumentException("Invalid proof size");
        int[] lookup=new int[16];
        Arrays.fill(lookup,-1);
        for(int i=0;i<Photo.codes.length;i++)lookup[Photo.codes[i]]=i;
        byte[] indices=new byte[Photo.W*Photo.H];
        for(int i=0;i<raw.length;i++){
            int a=lookup[(raw[i]>>>4)&15],b=lookup[raw[i]&15];
            if(a<0||b<0)throw new IllegalStateException("Unknown pigment code");
            indices[2*i]=(byte)a;indices[2*i+1]=(byte)b;
        }
        return indices;
    }

    int[] paperSnapshot(){
        synchronized(preferences){
            int[] inks=Arrays.copyOf(Studio.PAPER,CalibrationPreferences.count(preferences));
            for(int i=0;i<inks.length;i++)inks[i]=preferences.getInt("ink"+i,inks[i]);
            return inks;
        }
    }
    int[] thumbnailPalette(){
        return preferences.getBoolean("libraryInkPreview",true)?paperSnapshot():Photo.palette.clone();
    }
    byte[] cachedSavedThumbnail(File file)throws Exception{
        int[] inks=thumbnailPalette();
        var slot=artwork.preview(file,"saved-v1/"+Arrays.toString(inks));
        byte[] png=slot==null?null:slot.load();
        if(png!=null)return png;
        png=encoder.encode(SavedPanelPreview.thumbnail(Studio.read(file),inks),SavedPanelPreview.WIDTH,SavedPanelPreview.HEIGHT);
        if(slot!=null)slot.write(png);
        return png;
    }
}
