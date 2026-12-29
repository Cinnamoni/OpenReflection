// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import android.graphics.Bitmap;
import java.io.*;
import java.nio.*;

/** Read the bounded JPEG EXIF orientation tag before ImageIO decoding. */
final class JpegOrientation {
    private static int orientation(byte[] segment){
        if(segment.length<14||segment[0]!=69||segment[1]!=120||segment[2]!=105||segment[3]!=102||segment[4]!=0||segment[5]!=0)return 1;
        ByteBuffer t=ByteBuffer.wrap(segment,6,segment.length-6).slice();
        if(t.get(0)==73&&t.get(1)==73)t.order(ByteOrder.LITTLE_ENDIAN);
        else if(t.get(0)==77&&t.get(1)==77)t.order(ByteOrder.BIG_ENDIAN);
        else return 1;
        if(t.getShort(2)!=42)return 1;
        long first=Integer.toUnsignedLong(t.getInt(4));
        if(first<8||first>t.capacity()-2)return 1;
        int n=Short.toUnsignedInt(t.getShort((int)first));
        for(int i=0;i<n;i++){
            long off=first+2+12L*i;
            if(off>t.capacity()-12)return 1;
            int p=(int)off;
            if(Short.toUnsignedInt(t.getShort(p))==0x112&&t.getShort(p+2)==3&&t.getInt(p+4)==1){
                int v=Short.toUnsignedInt(t.getShort(p+8));return v>=1&&v<=8?v:1;
            }
        }
        return 1;
    }
    static int read(File input)throws IOException{
        try(var in=new DataInputStream(new BufferedInputStream(new FileInputStream(input)))){
            if(in.readUnsignedShort()!=0xffd8)return 1;
            while(true){
                if(in.readUnsignedByte()!=255)return 1;
                int marker=in.readUnsignedByte();while(marker==255)marker=in.readUnsignedByte();
                if(marker==0xda||marker==0xd9)return 1;
                if(marker==1||marker>=0xd0&&marker<=0xd7)continue;
                int size=in.readUnsignedShort()-2;if(size<0)return 1;
                if(marker==0xe1){
                    byte[] section=in.readNBytes(size);if(section.length!=size)return 1;
                    int value=orientation(section);if(value!=1)return value;
                }else in.skipNBytes(size);
            }
        }catch(EOFException malformed){return 1;}
    }
    static Bitmap apply(Bitmap b,int orientation){
        if(orientation<=1||orientation>8)return b;
        int w=b.getWidth(),h=b.getHeight(),nw=orientation>=5?h:w,nh=orientation>=5?w:h;
        int[] source=new int[w*h],target=new int[nw*nh];b.getPixels(source,0,w,0,0,w,h);
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int xx=x,yy=y;
            switch(orientation){
                case 2:xx=w-1-x;break;
                case 3:xx=w-1-x;yy=h-1-y;break;
                case 4:yy=h-1-y;break;
                case 5:xx=y;yy=x;break;
                case 6:xx=h-1-y;yy=x;break;
                case 7:xx=h-1-y;yy=w-1-x;break;
                case 8:xx=y;yy=w-1-x;break;
            }
            target[yy*nw+xx]=source[y*w+x];
        }
        return Bitmap.createBitmap(target,nw,nh,Bitmap.Config.ARGB_8888);
    }
}
