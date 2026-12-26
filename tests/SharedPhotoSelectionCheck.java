// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.function.Function;
import java.util.function.Supplier;

final class SharedPhotoSelectionCheck {
    private static final Function<Object,String> CONTENT=value->
        value instanceof String&&((String)value).startsWith("content:")?(String)value:null;
    private static ArrayList<String> select(boolean multiple,Supplier<? extends Iterable<?>> streams,
            Supplier<? extends Iterable<?>> clip,Supplier<? extends Iterable<?>> data){
        return SharedPhotoSelection.select(multiple,streams,clip,data,CONTENT);
    }
    public static void main(String[] args){
        // A single explicit photo must not accidentally become a collage
        // when a sender supplies an additional clip or data URI.
        assert select(false,()->List.of("content:photo"),
            ()->List.of("content:preview"),()->List.of("content:other")).equals(List.of("content:photo"));
        // A malformed stream extra cannot discard a valid clip.
        assert select(false,()->{throw new ClassCastException("malformed");},
            ()->List.of("content:clip"),()->List.of()).equals(List.of("content:clip"));
        assert select(false,()->Arrays.asList(null,123,"file:local"),
            ()->List.of("https:remote"),()->List.of("content:data")).equals(List.of("content:data"));
        // Multiple streams retain order and remove duplicates. ClipData
        // is used only if no valid explicit streams exist.
        assert select(true,()->Arrays.asList("content:1",null,"content:2","content:1"),
            ()->List.of("content:preview"),()->List.of()).equals(List.of("content:1","content:2"));
        assert select(true,()->{throw new IllegalArgumentException("wrong list");},
            ()->List.of("content:3","content:4"),()->List.of()).equals(List.of("content:3","content:4"));
        assert select(false,()->List.of(),()->List.of("content:1","content:2"),()->List.of()).size()==1;
        List<String> many=new ArrayList<>();
        for(int i=0;i<30;i++)many.add("content:"+i);
        assert select(true,()->many,()->List.of(),()->List.of()).size()==SharedPhotoSelection.MAX_PHOTOS+1;
        assert select(true,()->List.of(),()->List.of(),()->List.of()).isEmpty();
    }
}
