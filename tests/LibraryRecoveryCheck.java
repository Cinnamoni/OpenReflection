// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.io.*;
import java.nio.file.Files;
import java.util.Arrays;

public class LibraryRecoveryCheck {
    public static void main(String[] args)throws Exception{
        File root=Files.createTempDirectory("library-recovery").toFile();
        File bin=new File(root,"trash");
        try{
            if(!bin.mkdir())throw new IOException();
            File project=new File(root,"1234567891011.json"),thumb=new File(root,"optional.thumb");
            File photo=new File(root,"1234567891011.png");
            File[] parts={photo,thumb,project};
            byte[] source={0,3,4,9},state={1,2,3};
            Files.write(photo.toPath(),source);
            Files.write(project.toPath(),state);
            RecoveryFiles.stage(parts,bin);
            assert photo.exists()&&project.exists();
            Files.delete(photo.toPath());Files.delete(project.toPath());
            Files.write(project.toPath(),source);
            try{RecoveryFiles.restore(parts,bin);throw new AssertionError("Overwrote active data");}
            catch(IOException expected){}
            assert !photo.exists()&&Arrays.equals(source,Files.readAllBytes(project.toPath()));
            Files.delete(project.toPath());
            RecoveryFiles.restore(parts,bin);
            assert !thumb.exists()&&Arrays.equals(source,Files.readAllBytes(photo.toPath()));
            assert Arrays.equals(state,Files.readAllBytes(project.toPath()));
            byte[] raster=Studio.chart();
            File favorite=new File(root,"a.e13"),sent=new File(root,"b.e13");
            Studio.write(root,raster,favorite);
            RecoveryFiles.linkOrCopy(favorite,sent);
            assert Files.isSameFile(favorite.toPath(),sent.toPath());
            Files.delete(sent.toPath());
            assert Arrays.equals(raster,Studio.read(favorite));
        }finally{
            if(bin.isDirectory())for(File f:bin.listFiles())f.delete();
            bin.delete();
            for(File f:root.listFiles())f.delete();
            root.delete();
        }
    }
}
