package org.openreflection.handoff;

// Each reader callback captures its own gate. A stale callback cannot
// deliver an ID into a later transfer, even if it completes after Stop.
final class TapGate {
 private boolean reading,closed;
 synchronized boolean enter(){
  if(reading||closed)return false;
  reading=true;return true;
 }
 synchronized boolean complete(boolean valid){
  if(!reading||closed)return false;
  reading=false;
  if(valid)closed=true;
  return true;
 }
 synchronized void close(){closed=true;}
}
