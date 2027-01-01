// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.concurrent.*;
import org.json.*;

/** Numeric request metrics only. Never include paths or input values. */
final class DesktopDiagnostics {
    static void started(DesktopArtworkCache artwork,long id,String name,long queued){
        var runtime=Runtime.getRuntime();
        var data=new JSONObject().put("id",id).put("started",name)
            .put("queueMs",TimeUnit.NANOSECONDS.toMillis(System.nanoTime()-queued))
            .put("heapMiB",(runtime.totalMemory()-runtime.freeMemory())>>20)
            .put("cacheHits",artwork.hits.sum()).put("cacheReads",artwork.reads.sum());
        DesktopProtocol.event(data);
    }
}
