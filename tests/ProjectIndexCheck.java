// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.File;
import java.nio.file.*;
import java.util.*;

public final class ProjectIndexCheck {
    public static void main(String[] args)throws Exception{
        Path root=Files.createTempDirectory("project-index-");
        try{
            ProjectIndex index=new ProjectIndex(root.toFile());
            assert index.list(false).isEmpty();
            final int count=89,thumbSize=24*1024;
            for(int i=0;i<count;i++){
                String id=String.format(java.util.Locale.ROOT,"%013d",i+1);
                Files.write(index.file(id,".json").toPath(),new byte[]{123,125});
                assert index.file(id,".json").setLastModified(1700000000000L+i*1000L);
                Files.write(index.file(id,".png").toPath(),new byte[64]);
                if(i!=0){
                    byte[] sample=new byte[thumbSize];Arrays.fill(sample,(byte)i);
                    Files.write(index.file(id,".thumb").toPath(),sample);
                }
            }
            List<Object> old=index.list(true),lazy=index.list(false);
            long[] eager=new long[21],metadata=new long[21];
            for(int i=0;i<eager.length;i++){
                long start=System.nanoTime();index.list(true);eager[i]=System.nanoTime()-start;
                start=System.nanoTime();index.list(false);metadata[i]=System.nanoTime()-start;
            }
            Arrays.sort(eager);Arrays.sort(metadata);
            assert old.size()==count&&lazy.size()==count;
            long bytes=0;
            for(int i=0;i<count;i++){
                List<?> a=(List<?>)old.get(i),b=(List<?>)lazy.get(i);
                assert a.size()==4&&b.size()==5;
                assert a.get(0).equals(b.get(0))&&a.get(1).equals(b.get(1))&&a.get(3).equals(b.get(3));
                assert b.get(2)==null;
                if(a.get(2)!=null){
                    bytes+=((byte[])a.get(2)).length;
                    assert ((Long)b.get(4))>0;
                    assert Arrays.equals((byte[])a.get(2),index.thumbnail((String)b.get(0)));
                }else assert b.get(4).equals(0L);
            }
            assert index.thumbnail("0000000000001")==null;
            try{index.thumbnail("../secret");throw new AssertionError("Invalid ID accepted");}catch(IllegalArgumentException expected){}
            // Retention is opt-in, counts only non-favourites, and never
            // selects the just-saved project (even with an old clock value).
            String first="0000000000001",last="0000000000089",star="0000000000002";
            Set<String> favourites=Set.of(star,last);
            assert index.expired(0,favourites,first).isEmpty();
            assert index.expired(100,favourites,first).isEmpty();
            assert index.expired(1,favourites,"0000000009999").isEmpty();
            List<String> expired=index.expired(5,favourites,first);
            assert expired.size()==count-favourites.size()-5;
            assert expired.get(0).equals("0000000000003");
            assert expired.get(expired.size()-1).equals("0000000000084");
            assert !expired.contains(first)&&!expired.contains(star)&&!expired.contains(last);
            List<String> allOtherNonFavourites=index.expired(1,favourites,first);
            assert allOtherNonFavourites.size()==count-favourites.size()-1;
            assert !allOtherNonFavourites.contains(first);
            assert index.expired(1,favourites,last).size()==count-favourites.size()-1;
            assert index.expired(1,new HashSet<>(Arrays.asList(first,star,last)),first)
                .size()==count-4;
            // Equal timestamps have a deterministic order, with the newest
            // ID kept. Selection itself never touches the project files.
            assert index.file(first,".json").setLastModified(index.file(last,".json").lastModified());
            assert index.expired(2,Collections.emptySet(),last).size()==count-2;
            assert !index.expired(2,Collections.emptySet(),last).contains(first);
            assert index.list(false).size()==count;
            assert bytes==88L*thumbSize;
            Map<String,String> originals=index.originals();
            assert originals.size()==count&&new HashSet<>(originals.values()).size()==1;
            byte[] different=new byte[64];different[63]=1;
            Files.write(index.file(first,".png").toPath(),different);
            assert index.file(first,".png").setLastModified(1600000000000L);
            Files.delete(index.file(star,".png").toPath());
            originals=index.originals();
            assert originals.size()==count-2&&!originals.containsKey(first)&&!originals.containsKey(star);
            assert index.list(false).size()==count;
            System.out.printf(java.util.Locale.ROOT,"89-project index: eager %d thumbnail bytes, metadata-only 0; warm median timings %.2f/%.2f ms%n",bytes,eager[10]/1e6,metadata[10]/1e6);
        }finally{
            try(var paths=Files.walk(root)){for(Path p:paths.sorted(Comparator.reverseOrder()).toList())Files.deleteIfExists(p);}
        }
    }
}
