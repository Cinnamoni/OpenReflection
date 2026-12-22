// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.LinkedHashMap;
import java.util.Map;

/** One worker owns each memo. Keys include complete settings and source geometry. */
final class RasterMemo {
    private final LinkedHashMap<Map<?,?>,byte[]> entries = new LinkedHashMap<>(12,.75f,true);
    private final int limit,entryLimit;
    private int budget;
    private int bytes;
    private Object calibration;
    RasterMemo(int limit){this(limit,16);}
    RasterMemo(int limit,int entryLimit){this.limit=limit;this.budget=limit;this.entryLimit=entryLimit;}
    synchronized void clear(){entries.clear();bytes=0;calibration=null;}
    synchronized byte[] find(Map<?,?> key,Object bank){
        if(bank!=calibration){clear();calibration=bank;}
        return entries.get(key);
    }
    synchronized void save(Map<?,?> key,byte[] raster){
        if(raster.length>budget)return;
        byte[] old=entries.put(new java.util.HashMap<>(key),raster);
        bytes+=raster.length-(old==null?0:old.length);
        evict();
    }
    synchronized void trim(boolean severe){budget=severe?0:limit/2;evict();}
    synchronized void restoreBudget(){budget=limit;}
    private void evict(){
        var it=entries.values().iterator();
        while(bytes>budget||entries.size()>entryLimit){
            bytes-=it.next().length;
            it.remove();
        }
    }
}
