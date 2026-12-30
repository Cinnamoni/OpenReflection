// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.ArrayList;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.function.*;

/** Only independent ranges may use this bounded shared pool. Diffusion remains serial. */
final class RenderWorkers {
    private static final int WORKERS=Math.min(3,Math.max(0,Runtime.getRuntime().availableProcessors()-1));
    private static volatile int allowed=WORKERS;
    static void budget(boolean low){allowed=low?Math.min(1,WORKERS):WORKERS;}
    // Only the desktop host activates this pool. Leave one logical processor
    // available for the UI on larger machines. Counts include the caller.
    private static final class Desktop {
        static final int THREADS=Math.max(WORKERS+1,Math.min(6,Runtime.getRuntime().availableProcessors()-1));
        static final ExecutorService POOL=pool(THREADS-1);
    }
    private static volatile ExecutorService desktopPool;
    static int desktopMaximumThreads(){return Desktop.THREADS;}
    static int desktopBudget(boolean low,int requested){
        if(requested<0||requested>4)throw new IllegalArgumentException("Invalid desktop CPU limit");
        desktopPool=Desktop.POOL;
        int ceiling=requested==0?Desktop.THREADS-1:Math.min(WORKERS,requested-1);
        allowed=low?Math.min(1,ceiling):ceiling;
        return allowed+1;
    }
    private static final ExecutorService POOL=pool(WORKERS);
    private static ExecutorService pool(int workers){
        return Executors.newFixedThreadPool(Math.max(1,workers),job->{
            Thread thread=new Thread(job,"openreflection-render");thread.setDaemon(true);return thread;
        });
    }
    private static final ThreadLocal<Boolean> INSIDE=new ThreadLocal<>();
    interface Range {void run(int start,int end);}
    static void rows(int width,int height,IntConsumer row){
        ranges(height,(long)width*height,(start,end)->{
            for(int y=start;y<end;y++){FrameTools.checkpoint(y);row.accept(y);}
        });
    }
    // Android parallelizes native-size independent shadow passes using its existing pool.
    static void desktopRanges(int count,long work,Range range){
        if(desktopPool==null&&(work<960000||allowed==0))range.run(0,count);
        else ranges(count,work,range);
    }
    static void ranges(int count,long work,Range range){
        int parts=work>=240000&&INSIDE.get()==null?Math.min(count,allowed+1):1;
        if(work<960000)parts=Math.min(parts,4);
        if(parts<=1){FrameTools.checkpoint(0);range.run(0,count);return;}
        BooleanSupplier parent=FrameTools.superseded.get();
        AtomicBoolean abort=new AtomicBoolean();
        BooleanSupplier stop=()->abort.get()||(parent!=null&&parent.getAsBoolean());
        ArrayList<Future<?>> futures=new ArrayList<>(parts-1);
        Throwable failure=null;
        ExecutorService executor=desktopPool==null?POOL:desktopPool;
        for(int i=1;i<parts;i++){
            int start=(int)((long)count*i/parts),end=(int)((long)count*(i+1)/parts);
            futures.add(executor.submit(()->{
                INSIDE.set(true);FrameTools.superseded.set(stop);
                try{FrameTools.checkpoint(0);range.run(start,end);}
                catch(RuntimeException|Error e){abort.set(true);throw e;}
                finally{FrameTools.superseded.remove();INSIDE.remove();}
            }));
        }
        INSIDE.set(true);FrameTools.superseded.set(stop);
        try{FrameTools.checkpoint(0);range.run(0,count/parts);}
        catch(RuntimeException|Error e){failure=e;abort.set(true);}
        finally{INSIDE.remove();if(parent==null)FrameTools.superseded.remove();else FrameTools.superseded.set(parent);}
        boolean interrupted=false;
        for(Future<?> future:futures){
            for(;;)try{future.get();break;}
            catch(InterruptedException e){interrupted=true;abort.set(true);if(failure==null)failure=new CancellationException();}
            catch(ExecutionException e){
                if(failure==null||failure instanceof CancellationException)failure=e.getCause();
                break;
            }
        }
        if(interrupted)Thread.currentThread().interrupt();
        if(failure instanceof Error)throw (Error)failure;
        if(failure instanceof RuntimeException)throw (RuntimeException)failure;
        if(failure!=null)throw new IllegalStateException(failure);
    }
}
