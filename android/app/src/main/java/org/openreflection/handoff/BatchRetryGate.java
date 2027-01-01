// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.concurrent.CompletableFuture;

// A status poll can arrive late. The Retry action must refer to the
// particular failure that was shown, not whichever photo is now waiting.
final class BatchRetryGate {
    private long sequence;
    private CompletableFuture<Boolean> pending;

    synchronized CompletableFuture<Boolean> begin(){
        if(pending!=null)throw new IllegalStateException("Retry already waiting");
        sequence++;
        pending=new CompletableFuture<>();
        return pending;
    }
    synchronized long awaiting(){
        return pending==null||pending.isDone()?0:sequence;
    }
    synchronized boolean retry(long id){
        return id!=0&&id==awaiting()&&pending.complete(true);
    }
    synchronized void cancel(){
        if(pending!=null)pending.complete(false);
    }
    synchronized void finish(CompletableFuture<Boolean> decision){
        if(pending==decision)pending=null;
    }
}
