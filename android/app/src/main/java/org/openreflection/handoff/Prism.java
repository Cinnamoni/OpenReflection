// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Standalone Spectra 6 targets. No installed or measured table is used. */
final class Prism {
    private static class Holder { static final Panel TABLE=Panel.prism(); }

    static Panel base(){return Holder.TABLE;}

    static Panel[] append(Panel[] local,Panel official){
        // Reserve both Official slots, even on a fresh install.
        Panel[] all=java.util.Arrays.copyOf(local,local.length+2);
        all[local.length]=official;
        if(official!=null)all[local.length+1]=official.enhancedOfficial();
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

    // Require both red and blue above green. Roll off gently towards
    // neutral paper, warm skin, blue skies and the black endpoint.
    static double violetWeight(int r,int g,int b){
        // A small blue excess in crimson is not a violet highlight.
        // Use relative hue in both the table and the regional ink selector.
        double ratio=(b-g)/(double)Math.max(1,r-g);
        return SpectraLooks.ramp((ratio-.20)/.30)
            *SpectraLooks.ramp((Math.min(r,b)-g-1)/12.)
            *SpectraLooks.ramp((Math.max(r,b)-18)/50.);
    }

    static int target(int r,int g,int b){
        return target(r,g,b,false);
    }

    static int target(int r,int g,int b,boolean plus){
        int span=Cartoon.spread(r,g,b);
        double y=(54*r+183*g+19*b)/256.;
        // Darken lower midtones without moving black or paper white.
        double depth=SpectraLooks.ramp(y/85.)*(1-SpectraLooks.ramp((y-100)/155.));
        double shade=33*depth*(1-.22*SpectraLooks.ramp((r-g)/60.)*(1-SpectraLooks.ramp((r-120)/55.)));
        // Standard+ eases into the original shade curve, rejoining it
        // near mid-grey. Keep more chroma below the same low-light knee.
        if(plus)shade*=SpectraLooks.ramp((y-14)/120.);
        double low=1-SpectraLooks.ramp((y-60)/65.);
        double chroma=SpectraLooks.ramp((span-6)/35.);
        double red=SpectraLooks.ramp((r-Math.max(g,b))/78.);
        double warm=SpectraLooks.ramp((r-g)/36.)*SpectraLooks.ramp((r-b)/30.);
        // Pink and peach need less green in the upper midtones. Fade before
        // highlights and keep strong orange and saturated reds separate.
        double rose=warm*SpectraLooks.ramp((y-95)/80.)*(1-SpectraLooks.ramp((y-193)/52.))
            *(1-SpectraLooks.ramp((g-b-12)/18.))*(1-SpectraLooks.ramp((span-65)/75.));
        double vivid=chroma*SpectraLooks.ramp((y-58)/85.)*(1-SpectraLooks.ramp((y-154)/84.));
        double scarlet=red*SpectraLooks.ramp((r-105)/68.);
        double gain=vivid*(.26+.17*red)*(1-rose)-(plus?.32:.56)*low;
        double peach=SpectraLooks.ramp((g-b-14)/16.)*warm*SpectraLooks.ramp((y-162)/42.);
        double weight=(1-SpectraLooks.ramp((span-170)/85.))*(1-.91*peach);
        double lift=scarlet*(shade+16)*(1-rose);
        // Bright cyan was nearly unmodified at high saturation. Give blue
        // more coverage relative to green and paper white. Fade across hue,
        // highlights and shadows to avoid boundaries in sky gradients.
        double sky=SpectraLooks.ramp((b-r-25)/112.)*SpectraLooks.ramp((g-r-10)/76.)
            *SpectraLooks.ramp((b-g+26)/56.)*SpectraLooks.ramp((b-135)/96.);
        // Mauve petals need less red ink and a higher paper floor. Keep
        // warm pinks, vivid magenta and blue-dominant violets separate.
        double mauve=SpectraLooks.ramp((Math.min(r,b)-g-5)/32.)
            *(1-SpectraLooks.ramp((Math.abs(r-b)-12)/42.))
            *SpectraLooks.ramp((y-65)/55.)*(1-SpectraLooks.ramp((span-85)/80.));
        double gold=SpectraLooks.ramp((g-b-30)/60.)*SpectraLooks.ramp((r-g)/21.)
            *(1-SpectraLooks.ramp((r-g-42)/38.))*SpectraLooks.ramp((y-130)/55.);
        int mapped=Ultra.rgb(channel(r,weight*((r-y)*gain-shade+lift)-.24*r*sky-7*mauve-5*gold),
            channel(g,weight*((g-y)*gain-shade-28*rose)-.48*g*sky+17*mauve-10*gold),
            channel(b,weight*((b-y)*gain-shade-25*rose)+6*mauve-8*gold));
        if(!plus)return mapped;
        // Match muted blue-green backgrounds without muting saturated sky,
        // violets or the interpolation cells along the neutral diagonal.
        double muted=SpectraLooks.ramp((span-5)/16.)*(1-SpectraLooks.ramp((span-48)/45.))
            *SpectraLooks.ramp((y-35)/45.)*(1-SpectraLooks.ramp((y-152)/65.));
        double cool=muted*SpectraLooks.ramp((Math.min(g,b)-r-3)/12.);
        double foliage=muted*SpectraLooks.ramp((g-b-5)/16.)*(1-SpectraLooks.ramp((r-g-4)/18.));
        // Rosy midtones need a larger lift in red than in blue. Ease out
        // before warm beige, violet, saturated reds and near-paper glints.
        double skin=SpectraLooks.ramp((r-g-6)/26.)*(1-SpectraLooks.ramp((r-g-54)/36.))
            *(1-SpectraLooks.ramp((Math.abs(g-b)-5)/16.))
            *SpectraLooks.ramp((y-96)/84.)*(1-SpectraLooks.ramp((y-195)/48.));
        if(cool+foliage+skin>0){
            double blueDrop=Math.min(16,Math.max(0,b-r)*.49);
            mapped=Ultra.rgb((mapped>>16&255)+(int)Math.round(18*skin-2*foliage),
                (mapped>>8&255)+(int)Math.round(9*skin-5*cool-7*foliage),
                (mapped&255)+(int)Math.round(5*skin-blueDrop*cool-5*foliage));
        }
        // Ease yellow in warm midtones and pale paper. Leave the cells
        // touching neutral grey and deliberate saturated yellows alone.
        int warmth=Math.min(r,g)-b;
        if(warmth>5){
            double ease=SpectraLooks.ramp((warmth-5)/10.)
                *SpectraLooks.ramp((y-40)/65.)
                *(1-SpectraLooks.ramp((span-75)/70.));
            int gap=Math.min(mapped>>16&255,mapped>>8&255)-(mapped&255);
            mapped+=(int)Math.round(ease*Math.min(5,Math.max(0,gap)*.10));
        }
        // Compress only the cool component of strongly red targets. Keep
        // some blue for cherry reds and taper out before pink and magenta.
        double protect=SpectraLooks.ramp((r-g-55)/65.)
            *(1-SpectraLooks.ramp(((b-g)/(double)Math.max(1,r-g)-.16)/.29));
        int excess=(mapped&255)-(mapped>>8&255);
        if(protect>0&&excess>0)
            mapped-=Math.round(.65*protect*excess);
        // Adjacent grid nodes are up to five levels apart. Keep every
        // corner touching the neutral diagonal free of hue adjustments.
        double mask=violetWeight(r,g,b)*SpectraLooks.ramp((Math.min(r,b)-g-5)/8.);
        if(mask==0)return warmBalance(mapped);
        // Rebuild the tint on a common lightness axis, retaining the source
        // R-G to B-G ratio. Keep headroom for both saturated ribbon colours.
        double oldY=Quality.luma(mapped);
        double light=oldY+.60*(y-oldY)+7*SpectraLooks.ramp((span-30)/90.)
            *(1-SpectraLooks.ramp((y-150)/85.));
        double scale=Math.min(1.06,Math.min(light/(y-g),(255-light)/(Math.max(r,b)-y)));
        return warmBalance(Ultra.rgb(blend(mapped>>16&255,light+(r-y)*scale,mask),
            blend(mapped>>8&255,light+(g-y)*scale,mask),
            blend(mapped&255,light+(b-y)*scale,mask)));
    }

    // Corrections fitted to paired 16x16 pigment averages in normalized
    // panel RGB. Apply before table brightness, never to the ink anchors.
    static int warmBalance(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255;
        if(r-b<=5||g-b<=-6)return c;
        double y=(54*r+183*g+19*b)/256.;
        double warm=SpectraLooks.ramp((r-g-5)/18.)*SpectraLooks.ramp((r-b-5)/20.)
            *SpectraLooks.ramp((g-b+6)/12.);
        // Deep browns: reduce excess cool ink, fading out before black.
        double depth=warm*SpectraLooks.ramp((y-8)/22.)*(1-SpectraLooks.ramp((y-45)/55.));
        // Restore red coverage in peach midtones. Keep beige and scarlet separate.
        double peach=warm*SpectraLooks.ramp((y-80)/42.)*(1-SpectraLooks.ramp((y-176)/30.))
            *(1-SpectraLooks.ramp((g-b-18)/22.))*(1-SpectraLooks.ramp((r-g-74)/48.));
        // Light amber reflections need more yellow relative to white.
        double amber=SpectraLooks.ramp((y-192)/30.)*SpectraLooks.ramp((g-b-5)/30.)
            *(1-SpectraLooks.ramp((g-b-72)/54.))*SpectraLooks.ramp((r-b-5)/23.);
        return Ultra.rgb(r+(int)Math.round(14*peach-3*depth),
            g+(int)Math.round(4*peach-11*depth-3*amber),
            b+(int)Math.round(2*peach-12*depth-14*amber));
    }

    private static int blend(int from,double to,double weight){
        return (int)Math.round(from+(to-from)*weight);
    }
}
