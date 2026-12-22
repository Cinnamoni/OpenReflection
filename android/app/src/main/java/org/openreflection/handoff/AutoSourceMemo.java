// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.lang.ref.SoftReference;

/** One crop per scoring lane; only the option worker uses the prepared data.
 * A memory trim can clear the cache concurrently without blocking on analysis.
 */
final class AutoSourceMemo {
    private SoftReference<ProofScore.Prepared> proof;
    private SoftReference<AutoArtifacts.Prepared> artifacts;
    private long generation;

    ProofScore.Prepared proof(int[] pixels,int w,int l,int t,int r,int b){
        long ticket;
        synchronized(this){
            var ready=proof==null?null:proof.get();
            if(ready!=null&&ready.matches(pixels,w,l,t,r,b))return ready;
            ticket=generation;
        }
        var ready=new ProofScore.Prepared(pixels,w,l,t,r,b);
        synchronized(this){if(ticket==generation)proof=new SoftReference<>(ready);}
        return ready;
    }
    AutoArtifacts.Prepared artifacts(int[] pixels,int w,int l,int t,int r,int b){
        long ticket;
        synchronized(this){
            var ready=artifacts==null?null:artifacts.get();
            if(ready!=null&&ready.matches(pixels,w,l,t,r,b))return ready;
            ticket=generation;
        }
        var ready=new AutoArtifacts.Prepared(pixels,w,l,t,r,b);
        synchronized(this){if(ticket==generation)artifacts=new SoftReference<>(ready);}
        return ready;
    }
    synchronized void clear(){generation++;proof=null;artifacts=null;}
}
