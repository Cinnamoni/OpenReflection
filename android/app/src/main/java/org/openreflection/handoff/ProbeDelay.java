// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** A paired PC advertises a request for 90 seconds. Keep several opportunities per window. */
final class ProbeDelay {
    private long next;
    private int misses;
    boolean due(long now){return now>=next;}
    void reset(){next=0;misses=0;}
    void complete(long now,boolean found){
        if(found){reset();return;}
        misses=Math.min(4,misses+1);
        next=now+(misses<2?5000:misses<4?10000:25000);
    }
}
