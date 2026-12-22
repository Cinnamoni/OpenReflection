// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.*;
import java.util.Arrays;
import java.util.Comparator;
import java.util.UUID;

/** Bounded, app-private cache containing only explicit review PNG handoffs. */
final class ReviewShareFile {
    static final long MAX_AGE=24L*60*60*1000;
    static final int MAX_FILES=16;
    static boolean validName(String name){
        return name!=null&&name.matches("OpenReflection-[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\\.png");
    }
    static File resolve(File directory,String name)throws IOException{
        if(!validName(name))throw new FileNotFoundException();
        File root=directory.getCanonicalFile(),file=new File(root,name);
        if(!file.equals(file.getCanonicalFile())||!file.isFile())throw new FileNotFoundException();
        return file;
    }
    static synchronized File store(File directory,byte[] png)throws IOException{
        if(png==null||png.length<9||png[0]!=(byte)137||png[1]!=80||png[2]!=78||png[3]!=71
            ||png[4]!=13||png[5]!=10||png[6]!=26||png[7]!=10)throw new IOException("Invalid PNG");
        if(!directory.mkdirs()&&!directory.isDirectory())throw new IOException("Share cache unavailable");
        File[] old=directory.listFiles((d,n)->validName(n));
        if(old!=null){
            Arrays.sort(old,Comparator.comparingLong(File::lastModified).reversed());
            long cutoff=System.currentTimeMillis()-MAX_AGE;
            for(int i=0;i<old.length;i++)if(old[i].lastModified()<cutoff||i>=MAX_FILES-1)old[i].delete();
        }
        File next=new File(directory,"OpenReflection-"+UUID.randomUUID()+".png");
        File temp=File.createTempFile("pending-share-",".part",directory);
        try{
            try(FileOutputStream out=new FileOutputStream(temp)){out.write(png);}
            if(!temp.renameTo(next))throw new IOException("Could not store share image");
            return next;
        }finally{temp.delete();}
    }
    private ReviewShareFile(){}
}
