package org.openreflection.handoff;

import java.util.Arrays;

// Each render lane owns one cache. Invalidate downstream entries on a new crop.
final class PreviewCache {
    final RasterMemo memo=new RasterMemo(2880000);
    final MappedMemo mapped=new MappedMemo();
    final PanelPreview.Memo proof=new PanelPreview.Memo();
    String geometry,preparedKey;
    int[] pixels,prepared;
    boolean hit;
    String key(Main.State v,boolean correct,int[] paper){
        return Arrays.asList(v.profile,v.pc,v.filter,v.sat,v.contrast,v.bright,
            Arrays.toString(v.bands),Arrays.toString(v.mixer),v.sharp,v.clarity,v.texture,v.textureAmount,
            v.ev,v.curve,v.range,v.wr,v.wg,v.wb,v.lightCurve,correct,Arrays.toString(paper)).toString();
    }
    void update(String key,int[] next){
        memo.clear();mapped.clear();proof.clear();geometry=key;pixels=next;prepared=null;preparedKey=null;
    }
}
