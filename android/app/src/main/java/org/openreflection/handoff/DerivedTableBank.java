// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** All derivative slots refer to exactly one calibration snapshot.
 * Automatic retains MY_FRAME > SKIPPER. Explicit bases affect only derivatives.
 * Standalone tables keep their own identity.
 * Only materialize a requested grid (Adaptive needs five sibling grids).
 */
final class DerivedTableBank {
    static final int MY_FRAME=39;
    static final int PATCH_REVISION=1;
    static final String AUTOMATIC="Automatic", IDEAL="Ideal", REFINED="Skipper Refined", IMPORTED="Imported";
    // New installations use Skipper Balanced (the stable Skipper Refined key).
    static final String DEFAULT_PREFERENCE=REFINED;
    final Panel base;
    final String baseName;
    private final int[] samples;
    private final String preference;
    synchronized boolean matches(int[] measured,Panel imported,String requested){
        return preference.equals(normalize(requested))&&Arrays.equals(samples,validSamples(measured)?measured:null)
            &&current.panels[SpectraLooks.slot(35)]==imported;
    }
    static String normalize(String requested){
        return Arrays.asList(AUTOMATIC,Skipper.NAME,IDEAL,REFINED,SpectraLooks.MY_FRAME,IMPORTED).contains(requested)
            ?requested:AUTOMATIC;
    }
    static java.util.List<String> choices(boolean measured,boolean imported){
        java.util.List<String> out=new java.util.ArrayList<>(Arrays.asList(AUTOMATIC,Skipper.NAME,IDEAL,REFINED));
        if(measured)out.add(SpectraLooks.MY_FRAME);
        if(imported)out.add(IMPORTED);
        return out;
    }
    static String resolved(String requested,boolean measured,boolean imported){
        String choice=normalize(requested);
        return !AUTOMATIC.equals(choice)&&choices(measured,imported).contains(choice)?choice:baseName(measured);
    }
    // In-session proof identity: same named parent can acquire new input data
    // without changing its picker ID. Do not build any calibration grids merely
    // to answer a catalog request; the private camera inputs determine its LUT,
    // and the bundled LUTs cannot change during the lifetime of a pinned proof.
    static String previewIdentity(String requested,int[] measured,Panel imported){
        String effective=resolved(requested,validSamples(measured),imported!=null);
        String input=effective.equals(IMPORTED)?imported.contentIdentity():
            effective.equals(SpectraLooks.MY_FRAME)?cameraIdentity(measured):"bundled";
        return effective+"/"+PATCH_REVISION+"/"+input;
    }

    private static String cameraIdentity(int[] measured){
        try{
            java.security.MessageDigest digest=java.security.MessageDigest.getInstance("SHA-256");
            byte[] bytes=digest.digest(Arrays.toString(measured).getBytes(java.nio.charset.StandardCharsets.UTF_8));
            StringBuilder hex=new StringBuilder(64);
            for(byte b:bytes){int n=b&255;hex.append(Character.forDigit(n>>>4,16));hex.append(Character.forDigit(n&15,16));}
            return hex.toString();
        }catch(java.security.NoSuchAlgorithmException impossible){throw new AssertionError(impossible);}
    }

    static boolean isDerivative(int slot){return slot>=1&&slot<=14;}
    private PanelBank current;

    static boolean validSamples(int[] samples){
        if(samples==null||!CalibrationSheet.validLength(samples.length))return false;
        for(int s=0;s<=16;s+=8)
            if(((samples[1]>>>s)&255)-((samples[0]>>>s)&255)<40)return false;
        return true;
    }

    static String baseName(boolean measured){
        return measured?SpectraLooks.MY_FRAME:Skipper.NAME;
    }

    static String baseName(Panel[] panels){
        return baseName(panels[SpectraLooks.slot(MY_FRAME)]!=null);
    }

    DerivedTableBank(int[] measured,Panel imported){this(measured,imported,AUTOMATIC);}
    DerivedTableBank(int[] measured,Panel imported,String requested){
        samples=validSamples(measured)?measured.clone():null;
        preference=normalize(requested);
        Panel skipper=Skipper.table();
        Panel camera=samples==null?null:Prism.base().cameraTable(samples);
        baseName=resolved(preference,camera!=null,imported!=null);
        switch(baseName){
            case IDEAL:base=Skipper.ideal();break;
            case REFINED:base=Skipper.refined();break;
            case IMPORTED:base=imported;break;
            case SpectraLooks.MY_FRAME:base=camera;break;
            default:base=skipper;
        }
        Panel[] slots=new Panel[SpectraLooks.names.length+13];
        slots[0]=skipper; // legacy native slot; Flutter exposes only ID 40
        slots[SpectraLooks.slot(35)]=imported;
        slots[SpectraLooks.slot(MY_FRAME)]=camera;
        current=new PanelBank(slots,baseName,base);
    }

    private void fill(Panel[] slots,int i){
        if(i<0||i>=slots.length||slots[i]!=null)return;
        if(i==6){
            for(int j=1;j<=5;j++)fill(slots,j);
            Panel[] family=Arrays.copyOf(slots,6);
            family[0]=base;
            slots[i]=Panel.adaptive(family);
        }else if(i>=1&&i<=14)slots[i]=base.derive(i);
        else if(i==SpectraLooks.slot(Skipper.IDEAL))slots[i]=Skipper.ideal();
        else if(i==SpectraLooks.slot(Skipper.SMOOTH))slots[i]=Skipper.smooth();
        else if(i==SpectraLooks.slot(Skipper.REFINED)||i==SpectraLooks.slot(Skipper.TONED))slots[i]=Skipper.refined();
        else if(i==SpectraLooks.slot(Skipper.ID))slots[i]=Skipper.table();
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

