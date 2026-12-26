// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.file.Files;

final class RecoveryFiles {
    private RecoveryFiles(){}
    static void linkOrCopy(File src,File dst)throws IOException{
        try{Files.createLink(dst.toPath(),src.toPath());}
        catch(IOException|UnsupportedOperationException e){Files.copy(src.toPath(),dst.toPath());}
    }
    static void stage(File[] files,File dir)throws IOException{
        for(File f:files)if(f.exists())linkOrCopy(f,new File(dir,f.getName()));
    }
    static void restore(File[] files,File dir)throws IOException{
        // The last part is the authoritative project state or saved raster.
        if(!new File(dir,files[files.length-1].getName()).isFile())throw new IOException("Missing recovery data");
        for(File f:files){
            File src=new File(dir,f.getName());
            if(f.exists()&&(!src.exists()||!Files.isSameFile(f.toPath(),src.toPath())))
                throw new IOException("An active item already uses this name");
        }
        for(File f:files){
            File src=new File(dir,f.getName());
            if(src.exists()&&!f.exists())linkOrCopy(src,f);
        }
    }
}
