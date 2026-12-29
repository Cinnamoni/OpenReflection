// SPDX-License-Identifier: GPL-3.0-only
package android.util;
import java.io.*;
import java.nio.file.*;
public final class AtomicFile {
    private final File file;
    private File temp;
    public AtomicFile(File file){this.file=file.getAbsoluteFile();}
    public FileOutputStream startWrite()throws IOException{Files.createDirectories(file.toPath().getParent());temp=Files.createTempFile(file.toPath().getParent(),".openreflection-",".tmp").toFile();return new FileOutputStream(temp);}
    public void finishWrite(FileOutputStream out)throws IOException{
        out.getFD().sync();out.close();
        try{Files.move(temp.toPath(),file.toPath(),StandardCopyOption.REPLACE_EXISTING,StandardCopyOption.ATOMIC_MOVE);}
        catch(AtomicMoveNotSupportedException unsupported){Files.move(temp.toPath(),file.toPath(),StandardCopyOption.REPLACE_EXISTING);}
        temp=null;
    }
    public void failWrite(FileOutputStream out){try{out.close();if(temp!=null)Files.deleteIfExists(temp.toPath());}catch(IOException ignored){}}
    public byte[] readFully()throws IOException{return Files.readAllBytes(file.toPath());}
    public void delete(){try{Files.deleteIfExists(file.toPath());if(temp!=null)Files.deleteIfExists(temp.toPath());}catch(IOException ignored){}}
}
