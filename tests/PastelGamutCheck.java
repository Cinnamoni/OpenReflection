// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

/** High-key synthetic pastel ramps and distinct opt-in profile identifiers. */
final class PastelGamutCheck {
    static final int W=300,H=400;
    static int[] fixture(int w,int h){
        int[] p=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int t=y*30/h,u=x*20/w;
            p[y*w+x]=x<w/3?Ultra.rgb(210+t,155+u,210+t/2):
                x<2*w/3?Ultra.rgb(171+t,160+t,206+u):Ultra.rgb(130+t,195+t,220+u);
        }
        p[w*h/2+20]=0xffffffff;p[w*h/2+22]=0xff000000;
        return p;
    }
    static byte[] render(int[] src,Panel panel,int slot,int mode,int strength){return NeonGamutCheck.render(src,panel,slot,mode,strength);}
    public static void main(String[] args)throws Exception{
        Panel p=Skipper.table();int slot=SpectraLooks.slot(Skipper.ID);
        int old=ExtraDither.colour.length+Serpentine.names.length+11+ExperimentalDither.names.length;
        for(int j=0;j<3;j++)assert Serpentine.fromPicker(ExtraDither.colour,old+1+j)==NeonGamut.FIDELITY+j;
        for(int j=0;j<3;j++){
            int mode=PastelGamut.FIDELITY+j,index=old+4+j;
            assert Serpentine.fromPicker(ExtraDither.colour,index)==mode;
            assert Serpentine.fromPicker(ExtraDither.mono,ExtraDither.mono.length+Serpentine.names.length+13+ExperimentalDither.names.length+j)==-1;
            Look l=new Look();l.selectEditorProfile(Look.SKIPPER_ANIME_PROFILE+8+j,index);
            assert l.profile==Profile.ANIME&&!l.auto&&l.mode==mode;
            Look r=new Look();Look.restore(r,Look.encodeLook(l),new Panel[]{p});assert r.mode==mode;
        }
        for(int w:new int[]{150,300,600})assert PastelGamut.confidence(fixture(w,w*4/3),w)==1;
        for(int i=0;i<4;i++){
            int[] src=NeonGamutCheck.fixture(i);assert PastelGamut.confidence(src,W)==0:"non-pastel scene selected";
            byte[] base=render(src,p,slot,SkipperHybrid.BALANCED,100);
            for(int mode=PastelGamut.FIDELITY;mode<=PastelGamut.SILK;mode++)
                assert Arrays.equals(base,render(src,p,slot,mode,100)):"fallback changed";
        }
        int[] src=fixture(W,H);byte[] base=render(src,p,slot,SkipperHybrid.BALANCED,100),prior=base;
        double baseHue=NeonGamutCheck.hueError(src,base,p);
        for(int mode=PastelGamut.FIDELITY;mode<=PastelGamut.SILK;mode++){
            byte[] raw=render(src,p,slot,mode,100);
            assert !Arrays.equals(prior,raw):"duplicate pastel mode";
            assert Arrays.equals(raw,render(src,p,slot,mode,100)):"not deterministic";
            assert Vision.ink(raw,W*H/2+20)==1&&Vision.ink(raw,W*H/2+22)==0:"pure endpoints changed";
            double hue=NeonGamutCheck.hueError(src,raw,p);
            System.out.println(PastelGamut.name(mode)+" hue error "+hue+" versus "+baseHue);
            assert hue<baseHue:"pastel hue regression";prior=raw;
        }
        Panel imported=CameraLut.imported(p.exportCameraLut());
        assert Arrays.equals(render(src,p,slot,PastelGamut.BALANCE,100),
            render(src,imported,SpectraLooks.slot(35),PastelGamut.BALANCE,100));
        assert !Arrays.equals(render(src,p,slot,PastelGamut.BALANCE,100),render(src,p.brightness(10),slot,PastelGamut.BALANCE,100));
        Panel other=Prism.base();
        assert Arrays.equals(render(src,other,0,SkipperHybrid.BALANCED,100),render(src,other,0,PastelGamut.FIDELITY,100));
        assert Arrays.equals(render(src,p,slot,SkipperHybrid.BALANCED,0),render(src,p,slot,PastelGamut.SILK,0));
        // Native preview sizes must keep complete microtiles and legal wire codes.
        render(fixture(150,200),p,slot,PastelGamut.SILK,100);
        render(fixture(120,160),p,slot,PastelGamut.BALANCE,100);
        System.out.println("Pastel gamut: stable IDs, gate, import, brightness, hue, edge tiles and ink packing passed");
    }
}
