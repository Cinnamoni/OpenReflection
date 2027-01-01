// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.*;

public final class AndroidWorkCheck {
    public static void main(String[] args)throws Exception{
        ProbeDelay delay=new ProbeDelay();
        int probes=0;
        for(long now=0;now<3600000;now+=5000)if(delay.due(now)){
            probes++;delay.complete(now,false);
        }
        if(probes>150)throw new AssertionError(probes);
        delay.reset();
        if(!delay.due(0))throw new AssertionError();
        delay.complete(0,true);
        if(!delay.due(5000))throw new AssertionError();
        StudioWorker studio=new StudioWorker();
        var hold=new CountDownLatch(1);
        List<String> order=new ArrayList<>();
        try{
            studio.submit(()->{hold.await();return null;});
            studio.thumbnail(()->order.add("tile"));
            studio.execute(()->order.add("save"));
            Future<?> done=studio.submit(()->order.add("open"));
            hold.countDown();
            done.get(5,TimeUnit.SECONDS);
            studio.shutdown();
            if(!studio.awaitTermination(5,TimeUnit.SECONDS)||!order.equals(List.of("save","open","tile")))
                throw new AssertionError(order);
        }finally{hold.countDown();studio.shutdownNow();}
        System.out.println("Serial studio priority and idle listener probes/hour: "+probes);
    }
}
