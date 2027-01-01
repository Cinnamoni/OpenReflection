// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.graphics.*;
import java.io.*;

/** Desktop image decoding, orientation, subsampling and PNG encoding. */
final class DesktopImageDecoder {
    static Bitmap load(File file)throws IOException{
        // Inspect dimensions before decoding; downsample very large inputs.
        try(var stream=javax.imageio.ImageIO.createImageInputStream(file)){
            return decodePhoto(stream,JpegOrientation.read(file));
        }
    }
    static Bitmap decodePhoto(javax.imageio.stream.ImageInputStream stream,int orientation)throws IOException{
            return decodePhoto(stream,orientation,3200);
    }
    static Bitmap decodePhoto(javax.imageio.stream.ImageInputStream stream,int orientation,int limit)throws IOException{
            if(stream==null)throw new IOException("Could not open photo");
            var readers=javax.imageio.ImageIO.getImageReaders(stream);
            if(!readers.hasNext())throw new IOException("Unsupported photo format");
            var reader=readers.next();
            try{
                reader.setInput(stream,true,true);
                int w=reader.getWidth(0),h=reader.getHeight(0);
                if(w<=0||h<=0)throw new IOException("Invalid image size");
                var params=reader.getDefaultReadParam();
                int skip=Math.max(1,Math.max(w,h)/limit);
                params.setSourceSubsampling(skip,skip,0,0);
                var decoded=reader.read(0,params);
                w=decoded.getWidth();h=decoded.getHeight();
                double scale=Math.min(1,(double)limit/Math.max(w,h));
                return JpegOrientation.apply(Bitmap.fromDecoded(decoded,Math.max(1,(int)(w*scale)),
                    Math.max(1,(int)(h*scale))),orientation);
            }finally{reader.dispose();}
    }
    static byte[] bitmapPng(Bitmap b)throws IOException{
        var stream=new ByteArrayOutputStream();
        if(!b.compress(Bitmap.CompressFormat.PNG,100,stream))throw new IOException("Could not encode PNG");
        return stream.toByteArray();
    }
}
