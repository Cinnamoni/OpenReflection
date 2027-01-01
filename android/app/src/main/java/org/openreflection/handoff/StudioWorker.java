// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicLong;

/** Preserve FIFO across saves, sync and renders. Only disposable thumbnails may yield. */
final class StudioWorker extends ThreadPoolExecutor {
    private final AtomicLong order=new AtomicLong();
    private record Entry(boolean preview,long sequence,Runnable action) implements Runnable,Comparable<Entry>{
        public int compareTo(Entry other){
            int kind=Boolean.compare(preview,other.preview);
            return kind==0?Long.compare(sequence,other.sequence):kind;
        }
        public void run(){action.run();}
    }
    StudioWorker(){super(1,1,0,TimeUnit.MILLISECONDS,new PriorityBlockingQueue<>());}
    @Override public void execute(Runnable action){super.execute(new Entry(false,order.getAndIncrement(),action));}
    void thumbnail(Runnable action){super.execute(new Entry(true,order.getAndIncrement(),action));}
}
