// SPDX-License-Identifier: GPL-3.0-only
import android.util.AtomicFile;
import java.nio.file.*;
import java.nio.charset.StandardCharsets;
import java.util.*;

/** Synthetic paired comparison of durable write cost, isolated from UI/IPC. */
class WorkspaceWrite {
    static long save(AtomicFile file,byte[] bytes)throws Exception{
        long start=System.nanoTime();
        var out=file.startWrite();
        try{out.write(bytes);file.finishWrite(out);}
        catch(Exception e){file.failWrite(out);throw e;}
        return System.nanoTime()-start;
    }
    public static void main(String[] args)throws Exception{
        Path root=Files.createTempDirectory("or-write-bench-").toRealPath();
        AtomicFile.setWorkspace(root);
        try{
            AtomicFile before=new AtomicFile(root.resolve("desktop-before.json").toFile(),false),
                after=new AtomicFile(root.resolve("desktop-after.json").toFile());
            long[] a=new long[40],b=new long[40];
            for(int i=-5;i<40;i++){
                byte[] data=("{\"revision\":"+i+",\"fixture\":\""+
                    "a".repeat(4096)+"\"}").getBytes(StandardCharsets.UTF_8);
                long x,y;
                if(i%2==0){x=save(before,data);y=save(after,data);}
                else{y=save(after,data);x=save(before,data);}
                if(!Arrays.equals(before.readFully(),data)||!Arrays.equals(after.readFully(),data))
                    throw new AssertionError("Workspace write parity");
                if(i>=0){a[i]=x;b[i]=y;}
            }
            Arrays.sort(a);Arrays.sort(b);
            System.out.printf(Locale.ROOT,
                "40 paired 4KiB fsync saves: untracked p50 %.3f ms p95 %.3f; journal p50 %.3f ms p95 %.3f; exact bytes%n",
                (a[19]+a[20])/2e6,a[37]/1e6,(b[19]+b[20])/2e6,b[37]/1e6);
        }finally{
            AtomicFile.setWorkspace(null);
            try(var paths=Files.walk(root)){
                for(Path path:paths.sorted(Comparator.reverseOrder()).toList())Files.delete(path);
            }
        }
    }
}
