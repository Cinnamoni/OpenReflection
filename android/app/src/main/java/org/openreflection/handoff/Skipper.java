// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.DataInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;

/** Camera-derived Skipper table. This independent resource contains no vendor LUT. */
final class Skipper {
    static final String NAME="Skipper";
    static final int ID=40;
    private static final class Holder {
        static final Panel TABLE=load();
    }
    static Panel table(){return Holder.TABLE;}

    private static Panel load(){
        // Java resources are packaged alongside the Android classes. The
        // same resource is used by the desktop regression tests.
        try(InputStream in=Skipper.class.getResourceAsStream("skipper.bin")){
            if(in==null)throw new IOException("Missing bundled Skipper colour table");
            byte[] data=new byte[CameraLut.SIZE];
            new DataInputStream(in).readFully(data);
            if(in.read()!=-1)throw new IOException("Invalid Skipper LUT length");
            ByteBuffer header=ByteBuffer.wrap(data).order(ByteOrder.LITTLE_ENDIAN);
            if(header.getInt()!=0x31344945||header.getInt()!=1||header.getInt()!=6||
                header.getInt()!=18||header.getInt()!=3*CameraLut.CELLS||
                header.getInt()!=CameraLut.CELLS||header.getInt()!=CameraLut.MAGIC||
                header.getInt()!=CameraLut.FLAGS)
                throw new IOException("Invalid Skipper LUT header");
            return CameraLut.imported(data);
        }catch(IOException|IllegalArgumentException e){
            throw new IllegalStateException("Cannot load bundled Skipper colour table",e);
        }
    }
}
