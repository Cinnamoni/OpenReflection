package org.openreflection.handoff;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;
class TapCheck {
 public static void main(String[] args)throws Exception{
  TapGate gate=new TapGate();
  assert gate.enter();assert !gate.enter();assert gate.complete(false);
  AtomicInteger delivered=new AtomicInteger();
  ExecutorService pool=Executors.newFixedThreadPool(8);
  for(int i=0;i<1000;i++)pool.execute(()->{
   if(gate.enter()&&gate.complete(true))delivered.incrementAndGet();
  });
  pool.shutdown();assert pool.awaitTermination(10,TimeUnit.SECONDS);
  assert delivered.get()==1;assert !gate.enter();
  TapGate pending=new TapGate();assert pending.enter();pending.close();
  assert !pending.complete(true);assert !pending.enter();
  TapGate fresh=new TapGate();assert fresh.enter()&&fresh.complete(true);
  System.out.println("NFC duplicate suppression, invalid retry, stop and fresh tap passed");
 }
}
