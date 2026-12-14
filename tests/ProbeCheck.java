package org.openreflection.handoff;
import static org.openreflection.handoff.Probe.Phase.*;
class ProbeCheck{
 public static void main(String[] args){
  Probe p=new Probe();
  assert p.limit()==20;
  assert !p.advance(DISCOVERY,LISTEN);
  assert p.advance(DISCOVERY,MTU);
  p.mtu=247;assert p.limit()==244;
  p.mtu=517;assert p.limit()==512;
  p.received(7);assert p.count==0;
  assert p.advance(MTU,SUBSCRIBE);
  assert !p.advance(MTU,SUBSCRIBE);
  p.received(3);assert p.advance(SUBSCRIBE,LISTEN);
  p.received(12);assert p.advance(LISTEN,DONE);
  p.received(9);assert p.count==2&&p.bytes==15;
  System.out.println("Probe checks passed");
 }
}
