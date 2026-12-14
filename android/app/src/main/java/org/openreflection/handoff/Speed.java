package org.openreflection.handoff;
final class Speed {
 // No-response writes only for interior image fragments. Android callbacks pace the queue.
 static boolean quick(boolean fast,int index,int length,int limit){
  return fast&&index>0&&index%8!=7&&(long)(index+1)*(limit-1)<length;
 }
 static String stats(int bytes,long elapsed,int fast,int checked){
  return String.format(java.util.Locale.ROOT,"Image transfer: %,d bytes in %.2f s · %.1f KiB/s\nWrites: %d fast, %d acknowledged",
   bytes,elapsed/1000.0,bytes*1000.0/1024/Math.max(1,elapsed),fast,checked);
 }
}
