// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.io.*;
import java.nio.file.Files;
import java.util.Arrays;

final class ReviewShareFileCheck {
    public static void main(String[] args)throws Exception{
        File dir=Files.createTempDirectory("review-share").toFile();
        byte[] png={(byte)137,80,78,71,13,10,26,10,42};
        try{
            File unrelated=new File(dir,"private-photo.jpg");Files.write(unrelated.toPath(),new byte[]{7});
            File first=ReviewShareFile.store(dir,png);
            assert ReviewShareFile.validName(first.getName());
            assert Arrays.equals(Files.readAllBytes(ReviewShareFile.resolve(dir,first.getName()).toPath()),png);
            File second=ReviewShareFile.store(dir,png);assert !first.equals(second)&&first.exists();
            assert !ReviewShareFile.validName("../"+first.getName());
            assert !ReviewShareFile.validName("private-photo.jpg");
            try{ReviewShareFile.resolve(dir,"../"+first.getName());throw new AssertionError();}
            catch(FileNotFoundException expected){}
            try{ReviewShareFile.store(dir,new byte[]{1,2});throw new AssertionError();}
            catch(IOException expected){}
            first.setLastModified(System.currentTimeMillis()-ReviewShareFile.MAX_AGE-1000);
            ReviewShareFile.store(dir,png);assert !first.exists();
            for(int i=0;i<ReviewShareFile.MAX_FILES+4;i++)ReviewShareFile.store(dir,png);
            assert dir.listFiles((d,n)->ReviewShareFile.validName(n)).length<=ReviewShareFile.MAX_FILES;
            assert unrelated.exists()&&Arrays.equals(Files.readAllBytes(unrelated.toPath()),new byte[]{7});
            System.out.println("Review share PNG bytes, unique names, read path restrictions, bounded cleanup and unrelated-file protection passed");
        }finally{for(File f:dir.listFiles())f.delete();dir.delete();}
    }
}
