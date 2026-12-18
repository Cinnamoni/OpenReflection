// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Standalone Spectra 6 targets. No installed or measured table is used. */
final class Prism {
    static final String NAME="Prism 6";
    private static class Holder { static final Panel TABLE=Panel.prism(); }

    static Panel[] append(Panel[] local,Panel official){
        // Keep the optional Official slot reserved, even on a fresh install.
        Panel[] all=java.util.Arrays.copyOf(local,local.length+2);
        all[local.length]=official;
        all[local.length+1]=Holder.TABLE;
        return all;
    }

    // Ease into channel limits so saturated gradients retain their shading.
    private static int channel(int value,double offset){
        if(offset==0)return value;
        double room=offset>0?255-value:value;
        if(room==0)return value;
        double step=offset*Math.min(room/(room+Math.abs(offset)),.70*room/Math.abs(offset));
        return (int)Math.round(value+step);
    }

    static int target(int r,int g,int b){
        int span=Cartoon.spread(r,g,b);
        if(span<=8)return Ultra.rgb(r,g,b);
        double y=(54*r+183*g+19*b)/256.;
        double mid=4*y*(255-y)/65025.;
        double chroma=SpectraLooks.ramp((span-8)/55.);
        double red=SpectraLooks.ramp((r-Math.max(g,b))/78.);
        double skin=SpectraLooks.ramp((y-100)/76.)*SpectraLooks.ramp((r-g)/26.)
            *SpectraLooks.ramp((g-b+4)/24.)*SpectraLooks.ramp((160-span)/56.);
        // Expand colour differences in midtones. Reduce the gain near paper
        // white, near grey, and in the warm highlights common in faces.
        double amount=chroma*mid*(1-.92*skin);
        double gain=amount*(.33+.19*red);
        // Give deep reds more coverage without making orange or violet
        // shadows turn scarlet. Limit the extra drive near the red endpoint.
        double drive=amount*red*22*(255-r)/140.;
        return Ultra.rgb(channel(r,(r-y)*gain+drive),
            channel(g,(g-y)*gain),channel(b,(b-y)*gain));
    }
}
