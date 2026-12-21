// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Objects;

/** One immutable intermediate per render lane. Ditherers mutate their input,
 *  so neither the saved array nor the caller's source may be shared. */
final class MappedMemo {
    private Object key;
    private int[] values;
    boolean hit;
    void clear(){key=null;values=null;hit=false;}
    boolean restore(Object wanted,int[] target){
        hit=values!=null&&Objects.equals(key,wanted)&&values.length==target.length;
        if(hit)System.arraycopy(values,0,target,0,target.length);
        return hit;
    }
    void save(Object wanted,int[] target){
        // Largest supported frame is 1200x1600. One full-resolution array only.
        if(target.length>1920000)return;
        key=wanted;values=target.clone();
    }
}
