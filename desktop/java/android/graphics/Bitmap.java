// SPDX-License-Identifier: GPL-3.0-only
package android.graphics;
import java.awt.*;
import java.awt.image.BufferedImage;
import java.io.*;
import javax.imageio.ImageIO;

/** Desktop pixel surface, not an Android runtime. Used only by the shared editor pipeline. */
public final class Bitmap {
    public enum Config { ARGB_8888 }
    public enum CompressFormat { PNG }
    private static final java.util.concurrent.atomic.AtomicInteger IDS=new java.util.concurrent.atomic.AtomicInteger();
    final BufferedImage image;
    private Canvas canvas;
    void attach(Canvas next){if(canvas!=null)canvas.release();canvas=next;}
    private final int id=IDS.incrementAndGet();
    Bitmap(BufferedImage image){this.image=image;}
    public int getWidth(){return image.getWidth();}
    public int getHeight(){return image.getHeight();}
    public int getGenerationId(){return id;}
    public static Bitmap createBitmap(int w,int h,Config config){
        return new Bitmap(new BufferedImage(w,h,BufferedImage.TYPE_INT_ARGB));
    }
    public static Bitmap createBitmap(int[] pixels,int w,int h,Config config){
        Bitmap b=createBitmap(w,h,config);b.setPixels(pixels,0,w,0,0,w,h);return b;
    }
    /** Convert directly into the final ARGB raster. Avoid a full getRGB scratch
     * array and, for standard opaque JPEG data, a full intermediate bitmap. */
    public static Bitmap fromDecoded(BufferedImage image,int width,int height){
        int w=image.getWidth(),h=image.getHeight();
        if(image.getType()==BufferedImage.TYPE_INT_ARGB||
            (image.getType()==BufferedImage.TYPE_3BYTE_BGR&&(width!=w||height!=h)))
            return createScaledBitmap(new Bitmap(image),width,height,true);
        Bitmap converted=createBitmap(w,h,Config.ARGB_8888);
        var buffer=(java.awt.image.DataBufferInt)converted.image.getRaster().getDataBuffer();
        image.getRGB(0,0,w,h,buffer.getData(),0,w);
        return createScaledBitmap(converted,width,height,true);
    }
    public static Bitmap createScaledBitmap(Bitmap source,int w,int h,boolean filter){
        if(source.getWidth()==w&&source.getHeight()==h)return source;
        Bitmap b=createBitmap(w,h,Config.ARGB_8888);
        Graphics2D g=b.image.createGraphics();
        try{g.setRenderingHint(RenderingHints.KEY_INTERPOLATION,filter?RenderingHints.VALUE_INTERPOLATION_BILINEAR:RenderingHints.VALUE_INTERPOLATION_NEAREST_NEIGHBOR);
            g.drawImage(source.image,0,0,w,h,null);}finally{g.dispose();}
        return b;
    }
    // The editor surfaces already contain straight ARGB words. Raster bulk
    // transfers preserve hidden RGB at alpha zero and avoid per-pixel conversion.
    private boolean packed(int[] p,int offset,int stride,int w,int h){
        return image.getType()==BufferedImage.TYPE_INT_ARGB&&offset==0&&stride==w&&
            w>0&&h>0&&p!=null&&(long)w*h<=p.length;
    }
    public void getPixels(int[] p,int offset,int stride,int x,int y,int w,int h){
        if(packed(p,offset,stride,w,h))image.getRaster().getDataElements(x,y,w,h,p);
        else image.getRGB(x,y,w,h,p,offset,stride);
    }
    public void setPixels(int[] p,int offset,int stride,int x,int y,int w,int h){
        if(packed(p,offset,stride,w,h))image.getRaster().setDataElements(x,y,w,h,p);
        else image.setRGB(x,y,w,h,p,offset,stride);
    }
    public boolean compress(CompressFormat format,int quality,OutputStream stream){
        try{return ImageIO.write(image,"png",stream);}catch(IOException e){return false;}
    }
    public void recycle(){if(canvas!=null){canvas.release();canvas=null;} /* GC owns the image. */}
}
