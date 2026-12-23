// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Bounded scene-conditioned target correction for low-chroma navy skies.
 * Use the independently calibrated blue and black anchors, preserving other
 * hues and expanding the compressed luminance differences in dark clouds. */
final class NavyDusk {
    private static float ramp(float x){
        float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);
    }
    static int correct(int source,int mapped,Panel panel,int strength,float relief){
        int r=source>>16&255,g=source>>8&255,b=source&255;
        float y=(54*r+183*g+19*b)/256f;
        int span=Cartoon.spread(r,g,b);
        float mask=ramp((g-r-2)/9f)*ramp((b-g-6)/14f)*ramp((b-r-9)/13f)
            *ramp((y-8)/14f)*ramp((87-y)/30f)*ramp((75-span)/27f);
        if(mask==0)return mapped;
        float power=mask*strength/100f;
        int R=mapped>>16&255,G=mapped>>8&255,B=mapped&255;
        int br=panel.component(4,0),bg=panel.component(4,1),bb=panel.component(4,2);
        float blueL=(54*br+183*bg+19*bb)/256f;
        if(blueL<=0)return mapped;
        float f=Math.max(0,Math.min(1,(54*R+183*G+19*B)/(256f*blueL)));
        float contrast=Math.max(-12,Math.min(15,(y-42)*.8f+Math.max(-12,Math.min(12,relief))))*power;
        float dr=(br*f-R)*.30f*power+contrast;
        float dg=(bg*f-G)*.30f*power+contrast;
        float db=(bb*f-B)*.30f*power+contrast;
        float cap=Math.min(1,24/Math.max(.001f,Math.max(Math.abs(dr),Math.max(Math.abs(dg),Math.abs(db)))));
        return Ultra.rgb(Render.clip(Math.round(R+dr*cap)),Render.clip(Math.round(G+dg*cap)),Render.clip(Math.round(B+db*cap)));
    }
    private NavyDusk(){}
}
