// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.function.Function;
import java.util.function.Supplier;

/** Select the declared stream(s), using clip/data as fallbacks, not additions. */
final class SharedPhotoSelection {
    static final int MAX_PHOTOS=12;
    private SharedPhotoSelection(){}
    static <T> ArrayList<T> select(boolean multiple, Supplier<? extends Iterable<?>> streams,
            Supplier<? extends Iterable<?>> clip, Supplier<? extends Iterable<?>> data,
            Function<Object,T> content){
        // Keep the extra item as an explicit over-limit sentinel.
        int limit=multiple?MAX_PHOTOS+1:1;
        for(Supplier<? extends Iterable<?>> source:java.util.Arrays.asList(streams,clip,data)){
            LinkedHashSet<T> found=new LinkedHashSet<>();
            try{
                Iterable<?> entries=source.get();
                if(entries!=null)for(Object entry:entries){
                    T photo=content.apply(entry);
                    if(photo!=null&&found.add(photo)&&found.size()>=limit)break;
                }
            }catch(RuntimeException malformed){
                // A broken or differently typed extra does not invalidate
                // a usable ClipData fallback, or entries already collected.
            }
            if(!found.isEmpty())return new ArrayList<>(found);
        }
        return new ArrayList<>();
    }
}
