// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;

public final class PreviewSchedulerCheck {
    private static void await(CountDownLatch latch){
        try{if(!latch.await(5,TimeUnit.SECONDS))throw new AssertionError("Preview scheduler timed out");}
        catch(InterruptedException e){throw new AssertionError(e);}
    }
    // Closing a tool while Auto is scoring must not turn valid candidates
    // into missing scores. Exercise both running/queued jobs deterministically.
    private static void closeDuringAuto(){
        PreviewScheduler scheduler=new PreviewScheduler();
        CountDownLatch started=new CountDownLatch(1),release=new CountDownLatch(1),done=new CountDownLatch(2);
        AtomicInteger lostScores=new AtomicInteger(),droppedTools=new AtomicInteger();
        scheduler.submit(PreviewScheduler.SCORE,"auto/batch",stop->{
            started.countDown();await(release);
            if(stop.getAsBoolean())lostScores.incrementAndGet();
            done.countDown();
        },()->{lostScores.incrementAndGet();done.countDown();});
        await(started);
        scheduler.submit(PreviewScheduler.SCORE,null,stop->{
            if(stop.getAsBoolean())lostScores.incrementAndGet();
            done.countDown();
        },()->{lostScores.incrementAndGet();done.countDown();});
        scheduler.submit(PreviewScheduler.ADJUST,"mixer",stop->{throw new AssertionError("Closed mixer ran");},droppedTools::incrementAndGet);
        scheduler.submit(PreviewScheduler.TILE,null,stop->{throw new AssertionError("Closed tile ran");},droppedTools::incrementAndGet);
        scheduler.closeOptions(false);
        assert droppedTools.get()==2;
        release.countDown();await(done);
        if(lostScores.get()!=0){
            scheduler.close();
            throw new AssertionError("Tool dismissal lost "+lostScores.get()+" Auto scoring requests");
        }
        CountDownLatch started2=new CountDownLatch(1),release2=new CountDownLatch(1),done2=new CountDownLatch(1);
        scheduler.submit(PreviewScheduler.SCORE,"auto/batch",stop->{
            started2.countDown();await(release2);
            if(stop.getAsBoolean())lostScores.incrementAndGet();
            done2.countDown();
        },()->{throw new AssertionError("Running score discarded twice");});
        await(started2);
        scheduler.submit(PreviewScheduler.SCORE,null,stop->{throw new AssertionError("Cancelled score ran");},lostScores::incrementAndGet);
        scheduler.closeOptions(true);
        release2.countDown();await(done2);
        assert lostScores.get()==2:"Explicit cancellation must stop active and queued scoring";
        scheduler.close();
    }
    public static void main(String[] args){
        PreviewScheduler scheduler=new PreviewScheduler();
        List<String> order=Collections.synchronizedList(new ArrayList<>());
        CountDownLatch started=new CountDownLatch(1),release=new CountDownLatch(1),done=new CountDownLatch(5);
        AtomicInteger dropped=new AtomicInteger();
        scheduler.submit(PreviewScheduler.TILE,"proof/1/a",stop->{
            started.countDown();await(release);
            assert stop.getAsBoolean():"Running replacement must cancel cooperatively";
            order.add("old stopped");done.countDown();
        },()->{throw new AssertionError("Running job discarded twice");});
        await(started);
        Runnable discard=()->{dropped.incrementAndGet();};
        scheduler.submit(PreviewScheduler.PROJECT,null,stop->{order.add("project");done.countDown();},discard);
        scheduler.submit(PreviewScheduler.SCORE,null,stop->{order.add("score");done.countDown();},discard);
        scheduler.submit(PreviewScheduler.PROOF,"proof/1/a",stop->{throw new AssertionError("Superseded proof ran");},discard);
        scheduler.submit(PreviewScheduler.PROOF,"proof/1/a",stop->{order.add("proof");done.countDown();},discard);
        scheduler.submit(PreviewScheduler.ADJUST,"mixer",stop->{order.add("adjust");done.countDown();},discard);
        scheduler.submit(PreviewScheduler.PROOF,"proof/2/b",stop->{throw new AssertionError("Closed route ran");},discard);
        scheduler.cancelPrefix("proof/2/");
        assert dropped.get()==2:"Queued requests must complete immediately on cancellation";
        release.countDown();await(done);
        assert order.equals(Arrays.asList("old stopped","adjust","proof","score","project")):order;
        CountDownLatch started2=new CountDownLatch(1),release2=new CountDownLatch(1),done2=new CountDownLatch(1);
        scheduler.submit(PreviewScheduler.PROOF,null,stop->{
            started2.countDown();await(release2);assert stop.getAsBoolean();done2.countDown();
        },discard);
        await(started2);
        scheduler.submit(PreviewScheduler.TILE,null,stop->{throw new AssertionError("Invalidated tile ran");},discard);
        scheduler.cancelAll();
        assert dropped.get()==3;
        CountDownLatch cleaned=new CountDownLatch(1),newJob=new CountDownLatch(1);
        scheduler.maintain(()->{
            assert done2.getCount()==0:"Maintenance overlapped an active preview";
            cleaned.countDown();
        });
        // Another invalidation may cancel jobs, never the lane cleanup.
        scheduler.cancelAll();
        scheduler.submit(PreviewScheduler.ADJUST,null,stop->{
            assert cleaned.getCount()==0:"New preview started before cleanup";
            newJob.countDown();
        },discard);
        assert cleaned.getCount()==1;
        release2.countDown();await(done2);await(cleaned);await(newJob);
        scheduler.close();
        scheduler.submit(PreviewScheduler.PROOF,null,stop->{throw new AssertionError("Closed scheduler ran");},discard);
        assert dropped.get()==4;
        closeDuringAuto();
        System.out.println("Preview scheduler: priority, supersession, scoped cancellation and shutdown passed");
    }
}
