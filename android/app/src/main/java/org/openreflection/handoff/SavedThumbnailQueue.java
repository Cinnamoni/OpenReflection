// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.ArrayDeque;
import java.util.concurrent.Executor;
import java.util.concurrent.RejectedExecutionException;

/** Admit at most one saved thumbnail at a time to the shared studio worker. */
final class SavedThumbnailQueue {
    private record Request(Runnable work, Runnable reject) {}
    private final Executor worker;
    private final ArrayDeque<Request> waiting=new ArrayDeque<>();
    private boolean admitted,closed;

    SavedThumbnailQueue(Executor worker){this.worker=worker;}

    synchronized void offer(Runnable work,Runnable reject){
        if(closed){reject.run();return;}
        waiting.addLast(new Request(work,reject));
        admit();
    }

    private void admit(){
        if(admitted||waiting.isEmpty())return;
        Request request=waiting.removeFirst();
        admitted=true;
        try{
            worker.execute(()->{
                try{request.work.run();}
                finally{finished();}
            });
        }catch(RejectedExecutionException stopped){
            admitted=false;
            request.reject.run();
            close();
        }
    }

    private synchronized void finished(){
        admitted=false;
        admit();
    }

    synchronized void close(){
        closed=true;
        while(!waiting.isEmpty())waiting.removeFirst().reject.run();
    }
}
