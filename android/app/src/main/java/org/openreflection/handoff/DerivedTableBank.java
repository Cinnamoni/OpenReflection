// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** All derivative slots refer to exactly one calibration snapshot.
 * OFFICIAL > MY_FRAME > STANDARD; standalone tables keep their own identity.
 * Only materialize a requested grid (Adaptive needs five sibling grids).
 */
final class DerivedTableBank {
    static final int OFFICIAL=16, MY_FRAME=39;
    final Panel base;
    final String baseName;
    private final int[] samples;
    private final CalibrationCache cache;
    private final boolean cacheDerivatives;
    private OpenInk legacyCorrection;
    synchronized boolean matches(int[] measured,Panel official,Panel imported){
        return Arrays.equals(samples,validSamples(measured)?measured:null)
            &&current.panels[SpectraLooks.slot(OFFICIAL)]==official
            &&current.panels[SpectraLooks.slot(35)]==imported;
    }
    private PanelBank current;

    static boolean validSamples(int[] samples){
        if(samples==null||!CalibrationSheet.validLength(samples.length))return false;
        for(int s=0;s<=16;s+=8)
            if(((samples[1]>>>s)&255)-((samples[0]>>>s)&255)<40)return false;
        return true;
    }

    static String baseName(boolean official,boolean measured){
        return official?"Official":measured?SpectraLooks.MY_FRAME:"Standard";
    }

    static String baseName(Panel[] panels){
        return baseName(panels[SpectraLooks.slot(OFFICIAL)]!=null,
            panels[SpectraLooks.slot(MY_FRAME)]!=null);
    }

    DerivedTableBank(int[] measured,Panel official,Panel imported){this(measured,official,imported,null);}
    DerivedTableBank(int[] measured,Panel official,Panel imported,CalibrationCache cache){
        this.cache=cache;cacheDerivatives=cache!=null&&official==null;
        samples=validSamples(measured)?measured.clone():null;
        Panel standard=Prism.base();
        Panel camera=samples==null?null:cache==null?standard.cameraTable(samples):cache.cameraTable(samples);
        base=official!=null?official:camera!=null?camera:standard;
        baseName=baseName(official!=null,camera!=null);
        Panel[] slots=new Panel[SpectraLooks.names.length+8];
        slots[0]=standard;
        slots[SpectraLooks.slot(OFFICIAL)]=official;
        if(official!=null)slots[SpectraLooks.slot(33)]=official.enhancedOfficial();
        slots[SpectraLooks.slot(35)]=imported;
        slots[SpectraLooks.slot(MY_FRAME)]=camera;
        current=new PanelBank(slots);
    }

    private OpenInk legacyCorrection(){
        if(samples==null||Arrays.equals(samples,Studio.PAPER))return null;
        if(legacyCorrection==null)legacyCorrection=new OpenInk(samples);
        return legacyCorrection;
    }

    private Panel cached(int slot,Panel parent,Panel[] styles,java.util.function.Supplier<Panel> factory){
        // Never persist derivatives of installed vendor tables.
        if(!cacheDerivatives)return factory.get();
        return cache.panel(CalibrationCache.key("derived-"+slot,samples,parent.contentIdentity()),styles,factory);
    }

    private void fill(Panel[] slots,int i){
        if(i<0||i>=slots.length||slots[i]!=null)return;
        if(i==6){
            for(int j=1;j<=5;j++)fill(slots,j);
            Panel[] family=Arrays.copyOf(slots,6);
            family[0]=base;
            slots[i]=cached(i,base,family,()->Panel.adaptive(family));
        }else if(i>=1&&i<=13)slots[i]=cached(i,base,null,()->base.derive(i));
        else if(i==14)slots[i]=cached(i,slots[0],null,()->slots[0].style(14,legacyCorrection()));
        else if(i==SpectraLooks.STANDARD_PLUS)slots[i]=cached(i,slots[0],null,()->Panel.standardPlus(legacyCorrection()));
        else if(i==SpectraLooks.slot(34))slots[i]=Dke133.TABLE;
        else if(i==SpectraLooks.slot(37))slots[i]=CommunityPalettes.painter();
        else if(i==SpectraLooks.slot(38))slots[i]=CommunityPalettes.esp32();
    }

    synchronized PanelBank bank(int slot,boolean all){
        Panel[] previous=current.panels;
        if(!all&&(slot<0||slot>=previous.length||previous[slot]!=null))return current;
        Panel[] next=previous.clone();
        if(all)for(int i=1;i<next.length;i++)fill(next,i);
        else fill(next,slot);
        if(!Arrays.equals(previous,next))current=current.withLazyTables(next);
        return current;
    }

    // Classic Studio and the desktop tests use all local picker slots.
    synchronized Panel[] localTables(){
        Panel[] next=current.panels.clone();
        for(int i=1;i<SpectraLooks.names.length;i++)fill(next,i);
        if(!Arrays.equals(current.panels,next))current=current.withLazyTables(next);
        return Arrays.copyOf(current.panels,SpectraLooks.names.length);
    }
}
