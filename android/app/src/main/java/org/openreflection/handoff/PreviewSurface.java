package org.openreflection.handoff;

import android.graphics.*;
import android.view.Surface;
import io.flutter.view.TextureRegistry;

// The worker draws into Flutter's external texture without converting to PNG.
final class PreviewSurface {
    private final TextureRegistry.SurfaceTextureEntry entry;
    private final Surface surface;
    private int w,h;
    private boolean closed;
    PreviewSurface(TextureRegistry registry){
        entry=registry.createSurfaceTexture();
        surface=new Surface(entry.surfaceTexture());
    }
    long id(){return entry.id();}
    synchronized void draw(Bitmap b,int width,int height){
        if(closed)throw new IllegalStateException("Texture closed");
        if(w!=width||h!=height){
            entry.surfaceTexture().setDefaultBufferSize(width,height);
            w=width;h=height;
        }
        Canvas c=surface.lockCanvas(null);
        try{
            c.drawColor(Color.WHITE);
            c.drawBitmap(b,null,new Rect(0,0,c.getWidth(),c.getHeight()),new Paint(Paint.FILTER_BITMAP_FLAG));
        }finally{surface.unlockCanvasAndPost(c);}
    }
    synchronized void close(){
        closed=true;surface.release();entry.release();
    }
}
