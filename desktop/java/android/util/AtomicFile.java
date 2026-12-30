// SPDX-License-Identifier: GPL-3.0-only
package android.util;
import java.io.*;
import java.nio.file.*;
public final class AtomicFile {
    private static volatile Path workspace;
    // Set once in the desktop host after exclusive locking and startup recovery.
    public static void setWorkspace(Path root){workspace=root;}
    private final File file;
    private final boolean recovery;
    private File temp;
    private Path ready,root;
    public AtomicFile(File file){this(file,true);}
    public AtomicFile(File file,boolean recovery){this.file=file.getAbsoluteFile();this.recovery=recovery;}
    public FileOutputStream startWrite()throws IOException{
        Path target=file.toPath().normalize();
        Path configured=workspace;
        root=recovery&&WorkspaceJournal.tracks(configured,target)?configured:null;
        if(root!=null)WorkspaceJournal.createParent(root,target);
        else Files.createDirectories(target.getParent());
        temp=Files.createTempFile(target.getParent(),".openreflection-",".tmp").toFile();
        return new FileOutputStream(temp);
    }
    public void finishWrite(FileOutputStream out)throws IOException{
        out.getFD().sync();out.close();
        Path target=file.toPath().normalize();
        if(root!=null)ready=WorkspaceJournal.prepare(root,target,temp.toPath());
        try{Files.move(temp.toPath(),target,StandardCopyOption.REPLACE_EXISTING,StandardCopyOption.ATOMIC_MOVE);}
        catch(AtomicMoveNotSupportedException unsupported){
            // Never risk a non-atomic replacement of an app-owned workspace
            // file. External exports retain their established fallback.
            if(root!=null)throw unsupported;
            Files.move(temp.toPath(),target,StandardCopyOption.REPLACE_EXISTING);
        }
        temp=null;WorkspaceJournal.cleanup(ready);ready=null;
    }
    public void failWrite(FileOutputStream out){
        try{out.close();}catch(IOException ignored){}
        WorkspaceJournal.cleanup(ready);ready=null;
        try{if(temp!=null)Files.deleteIfExists(temp.toPath());}catch(IOException ignored){}
    }
    public byte[] readFully()throws IOException{return Files.readAllBytes(file.toPath());}
    public void delete(){try{Files.deleteIfExists(file.toPath());if(temp!=null)Files.deleteIfExists(temp.toPath());}catch(IOException ignored){}}
}
