// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.LinkedHashMap;
import java.util.Map;

/** One worker owns each memo. Keys are complete settings for one geometry. */
final class RasterMemo {
    private final LinkedHashMap<Map<?,?>,byte[]> entries = new LinkedHashMap<>(12,.75f,true);
    private final int limit;
    private int bytes;
    private Object calibration;
    RasterMemo(int limit){this.limit=limit;}
    void clear(){entries.clear();bytes=0;calibration=null;}
    byte[] find(Map<?,?> key,Object bank){
        if(bank!=calibration){clear();calibration=bank;}
        return entries.get(key);
    }
    void save(Map<?,?> key,byte[] raster){
        if(raster.length>limit)return;
        byte[] old=entries.put(new java.util.HashMap<>(key),raster);
        bytes+=raster.length-(old==null?0:old.length);
        var it=entries.values().iterator();
        while(bytes>limit||entries.size()>16){
            bytes-=it.next().length;
            it.remove();
        }
    }
}
