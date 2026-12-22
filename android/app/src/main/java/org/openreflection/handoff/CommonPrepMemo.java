// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;

/** Reuse immutable, profile-independent preprocessed crops in a preview lane.
 * Bounded to 960 KiB of int pixels; never caches native-sized frames.
 */
final class CommonPrepMemo {
    private final LinkedHashMap<String,int[]> entries=new LinkedHashMap<>(6,.75f,true);
    private static final int LIMIT=960000,COUNT=4;
    private int bytes;
    synchronized int[] find(String key){return entries.get(key);}
    synchronized void save(String key,int[] pixels){
        int size=pixels.length*4;
        if(size>LIMIT)return;
        int[] old=entries.put(key,pixels.clone());bytes+=size-(old==null?0:old.length*4);
        var it=entries.values().iterator();
        while(bytes>LIMIT||entries.size()>COUNT){bytes-=it.next().length*4;it.remove();}
    }
    synchronized void clear(){entries.clear();bytes=0;}
}
