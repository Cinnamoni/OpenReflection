// SPDX-License-Identifier: GPL-3.0-only
package android.graphics;
import java.io.*;
import javax.imageio.ImageIO;
public final class BitmapFactory {
    public static Bitmap decodeFile(String path){try{var b=ImageIO.read(new File(path));return b==null?null:new Bitmap(b);}catch(IOException e){return null;}}
    public static Bitmap decodeByteArray(byte[] bytes,int off,int len){try{var b=ImageIO.read(new ByteArrayInputStream(bytes,off,len));return b==null?null:new Bitmap(b);}catch(IOException e){return null;}}
}
