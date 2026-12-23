// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Many opt-in Skipper profiles intentionally render Balanced on an ordinary
 * image. Share the exact result within one preview lane, only after checking
 * the same source-space gate used by the actual renderer.
 */
final class SkipperFallbackMemo {
    private int[] source;
    private Panel table;
    private int brightness,strength,cutoff;
    private byte[] rendered;
    synchronized void clear(){source=null;table=null;rendered=null;}
    byte[] render(Look look,int[] pixels,Panel[] bank,int[] paper){
        int mode=look.mode;Panel selected=look.selectedTable(bank);
        boolean eligible=!look.diffusedLightActive()&&!look.sageSceneActive()&&!look.neonAdaptiveActive()&&pixels.length<=120000&&!look.auto&&!look.pc&&look.profile==Profile.ANIME&&
            look.adaptiveSharp==0&&look.strength>0&&selected!=null&&selected.hasCameraInkCoordinates()&&
            (look.calibration==SpectraLooks.slot(35)||look.calibration==SpectraLooks.slot(Skipper.ID));
        if(eligible){
            int w=FrameTools.width(pixels);
            boolean balanced=mode==SkipperHybrid.BALANCED||
                NeonGamut.valid(mode)&&NeonGamut.confidence(pixels,w)==0||
                PastelGamut.valid(mode)&&PastelGamut.confidence(pixels,w)==0;
            if(balanced){
                byte[] cached;
                synchronized(this){
                    cached=rendered!=null&&table==selected&&brightness==look.tableBrightness&&
                        strength==look.strength&&cutoff==look.shadowCutoff&&Arrays.equals(source,pixels)?rendered:null;
                }
                if(cached!=null){
                    // Look.renderColor mutates its work buffer. Preserve that
                    // contract and never expose the cached array to callers.
                    Studio.unpack(cached,Photo.palette,pixels);
                    return cached.clone();
                }
                int[] snapshot=pixels.clone();
                byte[] raw=look.renderColor(pixels,bank,paper);
                synchronized(this){
                    source=snapshot;table=selected;brightness=look.tableBrightness;strength=look.strength;
                    cutoff=look.shadowCutoff;rendered=raw.clone();
                }
                return raw;
            }
        }
        return look.renderColor(pixels,bank,paper);
    }
}
