// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.Executor;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.RejectedExecutionException;

public final class SavedThumbnailQueueCheck {
    private static final class ManualWorker implements Executor {
        final ArrayDeque<Runnable> tasks=new ArrayDeque<>();
        boolean reject;
        @Override public void execute(Runnable task){
            if(reject)throw new RejectedExecutionException();
            tasks.addLast(task);
        }
        void step(){tasks.removeFirst().run();}
        void finish(){while(!tasks.isEmpty())step();}
    }

    private static void await(CountDownLatch latch){
        try{
            if(!latch.await(5,TimeUnit.SECONDS))throw new AssertionError("timed out");
        }catch(InterruptedException e){
            Thread.currentThread().interrupt();
            throw new AssertionError(e);
        }
    }

    private static int actualWorker(boolean gated){
        ExecutorService worker=Executors.newSingleThreadExecutor();
        SavedThumbnailQueue queue=new SavedThumbnailQueue(worker);
        CountDownLatch first=new CountDownLatch(1),unblock=new CountDownLatch(1);
        CountDownLatch all=new CountDownLatch(89),opened=new CountDownLatch(1);
        AtomicInteger completed=new AtomicInteger(),ahead=new AtomicInteger(-1);
        try{
            for(int i=0;i<89;i++){
                final boolean initial=i==0;
                Runnable work=()->{
                    if(initial){first.countDown();await(unblock);}
                    completed.incrementAndGet();all.countDown();
                };
                if(gated)queue.offer(work,()->{throw new AssertionError("unexpected rejection");});
                else worker.execute(work);
            }
            await(first);
            worker.execute(()->{ahead.set(completed.get());opened.countDown();});
            unblock.countDown();await(opened);await(all);
            return ahead.get();
        }finally{
            unblock.countDown();queue.close();worker.shutdown();
        }
    }

    public static void main(String[] args){
        assert actualWorker(false)==89;
        assert actualWorker(true)==1;
        ManualWorker old=new ManualWorker();
        List<String> fifo=new ArrayList<>();
        for(int i=0;i<89;i++)old.execute(()->fifo.add("thumb"));
        old.execute(()->fifo.add("open"));
        old.finish();
        assert fifo.indexOf("open")==89;

        ManualWorker worker=new ManualWorker();
        SavedThumbnailQueue queue=new SavedThumbnailQueue(worker);
        List<String> order=new ArrayList<>();
        for(int i=0;i<89;i++){
            final int id=i;
            queue.offer(()->order.add("thumb"+id),()->{throw new AssertionError("unexpected rejection");});
        }
        assert worker.tasks.size()==1;
        worker.execute(()->order.add("save"));
        worker.execute(()->order.add("open"));
        worker.finish();
        assert order.size()==91;
        assert order.subList(0,4).equals(List.of("thumb0","save","open","thumb1"));
        for(int i=1;i<89;i++)assert order.get(i+2).equals("thumb"+i);

        List<String> completed=new ArrayList<>();
        queue.offer(()->{throw new IllegalStateException("test failure");},()->{throw new AssertionError();});
        queue.offer(()->completed.add("retry"),()->{throw new AssertionError();});
        try{worker.step();throw new AssertionError("failure did not propagate");}
        catch(IllegalStateException expected){assert expected.getMessage().equals("test failure");}
        worker.finish();
        assert completed.equals(List.of("retry"));

        queue.offer(()->completed.add("in-flight"),()->{throw new AssertionError();});
        queue.offer(()->{throw new AssertionError("ran after close");},()->completed.add("waiting rejected"));
        queue.close();
        queue.offer(()->{throw new AssertionError("ran after close");},()->completed.add("new rejected"));
        worker.finish();
        assert completed.equals(List.of("retry","waiting rejected","new rejected","in-flight"));

        ManualWorker shut=new ManualWorker();
        SavedThumbnailQueue rejected=new SavedThumbnailQueue(shut);
        shut.reject=true;
        rejected.offer(()->{throw new AssertionError();},()->completed.add("executor rejected"));
        rejected.offer(()->{throw new AssertionError();},()->completed.add("closed after rejection"));
        assert completed.subList(4,6).equals(List.of("executor rejected","closed after rejection"));
        System.out.println("Saved thumbnail queue: FIFO thumbnail jobs before open 89 -> 1; mutations, retry and shutdown verified");
    }
}
