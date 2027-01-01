// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.nio.file.*;

/** Keep workspace journal writes distinct from external exports. */
final class DesktopFiles {
    static void write(File dest,byte[] bytes)throws IOException{writeFile(dest,bytes,false);}
    static void writeWorkspace(File dest,byte[] bytes)throws IOException{writeFile(dest,bytes,true);}
    private static void writeFile(File dest,byte[] bytes,boolean recovery)throws IOException{
        android.util.AtomicFile file=new android.util.AtomicFile(dest,recovery);
        var out=file.startWrite();
        try{out.write(bytes);file.finishWrite(out);}catch(IOException|RuntimeException e){file.failWrite(out);throw e;}
    }
}
