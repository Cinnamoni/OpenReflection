package org.openreflection.handoff;

import android.content.ContentResolver;
import android.graphics.*;
import android.net.Uri;
import java.io.*;
import java.util.*;

// Decode only the visible region at delivery resolution. Android applies EXIF
// orientation before calculating the target dimensions and crop rectangle.
final class CollageInput {
    private static void configure(ImageDecoder d){
        d.setAllocator(ImageDecoder.ALLOCATOR_SOFTWARE);
        d.setTargetColorSpace(ColorSpace.get(ColorSpace.Named.SRGB));
    }
    private static byte[] png(Bitmap bitmap)throws IOException{
        try{
            ByteArrayOutputStream buffer=new ByteArrayOutputStream();
            if(!bitmap.compress(Bitmap.CompressFormat.PNG,100,buffer))
                throw new IOException("Photo conversion failed");
            return buffer.toByteArray();
        }finally{bitmap.recycle();}
    }
    static Map<String,Object> preview(ContentResolver resolver,Uri uri,int id)throws IOException{
        Map<String,Object> out=new HashMap<>();
        out.put("id",id);
        Bitmap b=ImageDecoder.decodeBitmap(ImageDecoder.createSource(resolver,uri),(decoder,info,src)->{
            configure(decoder);
            int w=info.getSize().getWidth(),h=info.getSize().getHeight();
            out.put("w",w);out.put("h",h);
            double scale=Math.min(1,640.0/Math.max(w,h));
            decoder.setTargetSize(Math.max(1,(int)Math.round(w*scale)),Math.max(1,(int)Math.round(h*scale)));
        });
        out.put("png",png(b));return out;
    }
    static byte[] crop(ContentResolver resolver,Uri uri,Map<String,Number> args)throws IOException{
        Bitmap b=ImageDecoder.decodeBitmap(ImageDecoder.createSource(resolver,uri),(decoder,info,src)->{
            configure(decoder);
            int w=info.getSize().getWidth(),h=info.getSize().getHeight();
            double scale=Math.min(1.0,args.get("scale").doubleValue()*1.15);
            w=Math.max(1,(int)Math.round(w*scale));h=Math.max(1,(int)Math.round(h*scale));
            decoder.setTargetSize(w,h);
            int l=Math.min(w-1,Math.max(0,(int)Math.round(w*args.get("left").doubleValue())));
            int t=Math.min(h-1,Math.max(0,(int)Math.round(h*args.get("top").doubleValue())));
            int r=Math.min(w,Math.max(l+1,(int)Math.round(w*args.get("right").doubleValue())));
            int bottom=Math.min(h,Math.max(t+1,(int)Math.round(h*args.get("bottom").doubleValue())));
            decoder.setCrop(new Rect(l,t,r,bottom));
        });
        return png(b);
    }
}
