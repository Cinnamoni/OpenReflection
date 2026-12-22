// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;

final class NeonGamutCheck {
    static final int W=300,H=400;
    static int[] fixture(int kind){
        int[] p=new int[W*H];
        for(int y=0;y<H;y++)for(int x=0;x<W;x++){
            int r=x*75/W,g=y*18/H;
            p[y*W+x]=kind==0?Ultra.rgb(125+r,12+g,150+r/4):
                kind==1?Ultra.rgb(64+r,46+g,24+g):
                kind==2?Ultra.rgb(22+g,44+g,70+r):Ultra.rgb(48+g,50+g,52+g);
        }
        p[W*H/2+70]=0xffffffff;p[W*H/2+72]=0xff000000;
        return p;
    }
    static byte[] render(int[] source,Panel panel,int slot,int mode,int strength){
        Look look=new Look();Look.frameDefault(look,true);look.profile=Profile.ANIME;
        look.auto=false;look.pc=false;look.selectTable(slot);look.mode=mode;look.strength=strength;look.finishControls(0,false);look.smartStrength=false;
        Panel[] bank=new Panel[slot+1];bank[slot]=panel;int[] p=source.clone();
        byte[] out=look.renderColor(p,bank,Studio.PAPER);
        assert out.length==p.length/2;
        for(int i=0;i<p.length;i++)assert p[i]==Photo.palette[Vision.ink(out,i)]:"wire/pixel mismatch";
        return out;
    }
    static double linear(int c){double x=c/255.;return x<=.04045?x/12.92:Math.pow((x+.055)/1.055,2.4);}
    static double angle(double r,double g,double b){
        double l=Math.cbrt(.4122214708*r+.5363325363*g+.0514459929*b),
            m=Math.cbrt(.2119034982*r+.6806995451*g+.1073969566*b),
            s=Math.cbrt(.0883024619*r+.2817188376*g+.6299787005*b);
        return Math.atan2(.0259040371*l+.7827717662*m-.8086757660*s,1.9779984951*l-2.4285922050*m+.4505937099*s);
    }
    static double hueError(int[] src,byte[] raw,Panel panel){
        double total=0;int count=0;
        for(int y=8;y<H-16;y+=8)for(int x=8;x<W-16;x+=8){
            double r=0,g=0,b=0,R=0,G=0,B=0;
            for(int yy=y;yy<y+8;yy++)for(int xx=x;xx<x+8;xx++){
                int i=yy*W+xx,c=src[i],ink=Vision.ink(raw,i);
                r+=linear(c>>16&255)/64;g+=linear(c>>8&255)/64;b+=linear(c&255)/64;
                R+=linear(panel.component(ink,0))/64;G+=linear(panel.component(ink,1))/64;B+=linear(panel.component(ink,2))/64;
            }
            double d=angle(r,g,b)-angle(R,G,B);
            total+=Math.abs(Math.atan2(Math.sin(d),Math.cos(d)));count++;
        }
        return total/count*180/Math.PI;
    }
    public static void main(String[] args)throws Exception{
        Panel p=Skipper.table();int slot=SpectraLooks.slot(Skipper.ID);
        int start=ExtraDither.colour.length+Serpentine.names.length+11+ExperimentalDither.names.length;
        assert Serpentine.fromPicker(ExtraDither.colour,start)==SkipperHybrid.NIGHT_PORTRAIT;
        for(int i=0;i<3;i++){
            int mode=NeonGamut.FIDELITY+i;
            assert Serpentine.fromPicker(ExtraDither.colour,start+1+i)==mode;
            assert Serpentine.fromPicker(ExtraDither.mono,ExtraDither.mono.length+Serpentine.names.length+10+ExperimentalDither.names.length+i)==-1;
            Look l=new Look();l.selectEditorProfile(Look.SKIPPER_ANIME_PROFILE+5+i,start+1+i);
            assert l.profile==Profile.ANIME&&!l.auto&&l.mode==mode;
            Look restored=new Look();Look.restore(restored,Look.encodeLook(l),new Panel[]{p});
            assert restored.mode==mode;
        }
        assert NeonGamut.confidence(fixture(0),W)==1;
        for(int kind=1;kind<=3;kind++){
            int[] src=fixture(kind);assert NeonGamut.confidence(src,W)==0;
            byte[] balanced=render(src,p,slot,SkipperHybrid.BALANCED,100);
            for(int mode=NeonGamut.FIDELITY;mode<=NeonGamut.POP;mode++)
                assert Arrays.equals(balanced,render(src,p,slot,mode,100)):"non-neon fallback changed";
        }
        int[] src=fixture(0);byte[] base=render(src,p,slot,SkipperHybrid.BALANCED,100);
        double baseError=hueError(src,base,p);byte[] prev=base;
        for(int mode=NeonGamut.FIDELITY;mode<=NeonGamut.POP;mode++){
            byte[] raw=render(src,p,slot,mode,100);
            assert !Arrays.equals(prev,raw):"duplicate or unchanged neon method";
            assert Arrays.equals(raw,render(src,p,slot,mode,100)):"nondeterministic";
            assert Vision.ink(raw,W*H/2+70)==1&&Vision.ink(raw,W*H/2+72)==0:"glints or pure black changed";
            double err=hueError(src,raw,p);System.out.println(NeonGamut.name(mode)+" hue error "+err+" vs "+baseError);
            assert err<baseError:"neon prototype did not improve hue";prev=raw;
        }
        Panel imported=CameraLut.imported(p.exportCameraLut());
        assert Arrays.equals(render(src,p,slot,NeonGamut.BALANCE,100),
            render(src,imported,SpectraLooks.slot(35),NeonGamut.BALANCE,100));
        assert !Arrays.equals(render(src,p,slot,NeonGamut.BALANCE,100),
            render(src,p.brightness(10),slot,NeonGamut.BALANCE,100));
        Panel other=Prism.base();
        assert Arrays.equals(render(src,other,0,SkipperHybrid.BALANCED,100),render(src,other,0,NeonGamut.FIDELITY,100));
        assert Arrays.equals(render(src,p,slot,SkipperHybrid.BALANCED,0),render(src,p,slot,NeonGamut.POP,0));
        System.out.println("Neon gamut profiles: stable picker IDs, import, fallback, hue, determinism, glints and ink packing passed");
    }
}
