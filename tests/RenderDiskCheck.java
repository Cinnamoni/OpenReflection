// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.io.*;
import java.nio.file.*;
import java.util.*;
final class RenderDiskCheck{
 public static void main(String[] args)throws Exception{
 File root=Files.createTempDirectory("cache").toFile();
 int[] p=new int[120000];byte[] data=new byte[60000];new Random(4).nextBytes(data);
 new RenderDisk(root,"a",p).write(data);
 assert Arrays.equals(new RenderDisk(root,"a",p).load(),data);
 assert new RenderDisk(root,"b",p).load()==null;
 p[100]=1;assert new RenderDisk(root,"a",p).load()==null;p[100]=0;
 File d=new File(root,"render-v1");File file=d.listFiles()[0];
 try(RandomAccessFile f=new RandomAccessFile(file,"rw")){f.write(123);}
 assert new RenderDisk(root,"a",p).load()==null;
 for(int i=0;i<104;i++)new RenderDisk(root,""+i,p).write(data);
 assert d.listFiles().length<=96;
 for(File item:d.listFiles())item.delete();d.delete();root.delete();System.out.println("disk checks passed");
 }
}
