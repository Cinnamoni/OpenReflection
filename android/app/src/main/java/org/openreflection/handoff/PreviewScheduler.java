// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.*;
import java.util.concurrent.*;
import java.util.function.*;

/** Serial ownership of preview caches, with FIFO ordering within each priority. */
final class PreviewScheduler {
    static final int ADJUST=0, PROOF=1, SCORE=2, TILE=3, PROJECT=4;
    private final PriorityQueue<Job> queue=new PriorityQueue<>(
        Comparator.comparingInt((Job j)->j.priority).thenComparingLong(j->j.order));
    // Cleanup is not a preview request: it must survive cancelAll and execute
    // before the next job, never concurrently with the lane's active buffers.
    private final ArrayDeque<Runnable> maintenance=new ArrayDeque<>();
    private final ExecutorService worker=Executors.newSingleThreadExecutor();
    private Job active;
    private boolean draining,closed;
    private long sequence;

    private static final class Job {
        final int priority;
        final long order;
        final String channel;
        final Consumer<BooleanSupplier> run;
        final Runnable discard;
        volatile boolean cancelled;
        Job(int p,long n,String key,Consumer<BooleanSupplier> task,Runnable drop){
            priority=p;order=n;channel=key;run=task;discard=drop;
        }
    }

    synchronized void submit(int priority,String channel,Consumer<BooleanSupplier> task,Runnable discard){
        if(closed){discard.run();return;}
        if(channel!=null)cancelMatching(job->channel.equals(job.channel));
        queue.add(new Job(priority,sequence++,channel,task,discard));
        if(!draining){draining=true;worker.execute(this::drain);}
    }
    synchronized void maintain(Runnable task){
        if(closed)return;
        maintenance.add(task);
        if(!draining){draining=true;worker.execute(this::drain);}
    }
    synchronized void cancelAll(){cancelMatching(key->true);}
    synchronized void cancelPrefix(String prefix){cancelMatching(job->job.channel!=null&&job.channel.startsWith(prefix));}
    // Auto's scores belong to the editor, not the temporary options route.
    // Only an explicit Auto cancellation (or source invalidation) cancels them.
    synchronized void closeOptions(boolean cancelAuto){cancelMatching(job->cancelAuto||job.priority!=SCORE);}
    private void cancelMatching(Predicate<Job> matches){
        if(active!=null&&matches.test(active))active.cancelled=true;
        for(Iterator<Job> it=queue.iterator();it.hasNext();){
            Job job=it.next();
            if(matches.test(job)){
                it.remove();job.cancelled=true;job.discard.run();
            }
        }
    }
    private void drain(){
        while(true){
            Job job;
            Runnable cleanup;
            synchronized(this){
                cleanup=maintenance.poll();
                job=cleanup==null?queue.poll():null;active=job;
                if(job==null&&cleanup==null){draining=false;return;}
            }
            if(cleanup!=null){cleanup.run();continue;}
            // Every queued job either executes once or completes via discard.
            try{
                if(job.cancelled)job.discard.run();
                else job.run.accept(()->job.cancelled);
            }finally{
                synchronized(this){active=null;}
            }
        }
    }
    synchronized void close(){closed=true;cancelAll();worker.shutdown();}
}
