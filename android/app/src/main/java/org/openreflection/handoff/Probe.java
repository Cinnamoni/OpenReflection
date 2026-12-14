package org.openreflection.handoff;
final class Probe {
 enum Phase {DISCOVERY,MTU,SUBSCRIBE,LISTEN,DONE}
 Phase phase=Phase.DISCOVERY;
 int count,bytes,mtu=23;
 boolean advance(Phase expected,Phase next){
  if(phase!=expected||next.ordinal()!=expected.ordinal()+1)return false;
  phase=next;return true;
 }
 int limit(){return Math.min(512,mtu-3);}
 void received(int n){
  if(phase==Phase.SUBSCRIBE||phase==Phase.LISTEN){count++;bytes+=n;}
 }
 String summary(){return count+" notifications, "+bytes+" bytes.";}
}
