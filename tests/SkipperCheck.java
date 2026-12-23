// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.io.InputStream;
import java.util.Arrays;
import java.util.Random;

final class SkipperCheck {
    static int node(int i){return i*255/63;}
    static int lo(int x){return Math.min(62,((x+1)*63-1)/255);}
    static int interpolate(Panel p,int rgb){
        int[] v={(rgb>>>16)&255,(rgb>>>8)&255,rgb&255};
        int[] k={lo(v[0]),lo(v[1]),lo(v[2])};
        int[] n={node(k[0]),node(k[1]),node(k[2])};
        int[] d={node(k[0]+1)-n[0],node(k[1]+1)-n[1],node(k[2]+1)-n[2]};
        int den=d[0]*d[1]*d[2];
        int[] sum=new int[3];
        for(int a=0;a<2;a++)for(int b=0;b<2;b++)for(int c=0;c<2;c++){
            int value=p.node(((k[0]+a)<<12)|((k[1]+b)<<6)|(k[2]+c));
            int weight=(a==1?v[0]-n[0]:n[0]+d[0]-v[0])*
                (b==1?v[1]-n[1]:n[1]+d[1]-v[1])*(c==1?v[2]-n[2]:n[2]+d[2]-v[2]);
            for(int ch=0;ch<3;ch++)sum[ch]+=weight*((value>>>(16-8*ch))&255);
        }
        return Ultra.rgb((sum[0]+den/2)/den,(sum[1]+den/2)/den,(sum[2]+den/2)/den);
    }
    // Independently specified colour patches. The appearance correction must
    // improve pink without converting ordinary blush, neutrals or true red.
    static void checkSkinAndRose(Panel skipper){
        final int w=300,h=400,slot=SpectraLooks.slot(Skipper.ID);
        int[] colors={Ultra.rgb(236,192,197),Ultra.rgb(237,174,174),
            Ultra.rgb(240,145,206),0xffff0000,Ultra.rgb(64,43,34),0xff808080};
        int[] source=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++)source[y*w+x]=colors[3*(y/200)+x/100];
        Panel[] bank=new Panel[slot+1];bank[slot]=skipper;
        for(int mode:new int[]{SkipperHybrid.BALANCED,Look.OFFICIAL,Look.REGIONAL}){
            Look look=new Look();Look.frameDefault(look,true);
            look.mode=mode;look.auto=false;look.profile=Profile.ANIME;
            look.selectTable(slot);look.finishControls(0,false);
            int[] pixels=source.clone();
            byte[] raw=look.renderColor(pixels,bank,Studio.PAPER);
            double[][] mean=new double[6][3];
            for(int y=0;y<h;y++)for(int x=0;x<w;x++){
                if(x%100<15||x%100>=85||y%200<15||y%200>=185)continue;
                int i=y*w+x,ink=Vision.ink(raw,i),c=Studio.PAPER[ink],q=3*(y/200)+x/100;
                assert pixels[i]==Photo.palette[ink];
                if(q==3)assert ink==3:"true red turned into another pigment";
                for(int k=0;k<3;k++)mean[q][k]+=(c>>(16-k*8)&255)/(70.*170.);
            }
            assert mean[0][1]>=160:"pale skin remains too dark/red";
            assert mean[0][0]-mean[0][1]<42:"excess red in pale skin";
            assert mean[0][1]-mean[1][1]>10:"blush and skin lost luminance separation";
            assert mean[1][0]-mean[1][1]>mean[0][0]-mean[0][1]+9:"blush warmth flattened";
            assert mean[2][2]-mean[2][1]>6:"rose is still orange-red";
            assert mean[2][0]-mean[2][2]<30:"rose is dominated by red ink";
            assert Math.abs(mean[5][0]-mean[5][1])<2&&Math.abs(mean[5][1]-mean[5][2])<2:
                "neutral tone coloured";
        }
    }
    // Six independently defined crimson shade bands exercise actual
    // Balanced diffusion. The correction should preserve increasing relief
    // while preventing the darkest red shade from turning blue.
    static void checkCrimsonDetail(Panel skipper){
        int w=300,h=400,slot=SpectraLooks.slot(Skipper.ID);int[] reds={95,115,135,155,175,195};
        int[] p=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int r=reds[x/50];p[y*w+x]=Ultra.rgb(r,Math.round(r*.34f),Math.round(r*.43f));
        }
        Look look=new Look();Look.frameDefault(look,true);look.profile=Profile.ANIME;look.auto=false;
        look.mode=SkipperHybrid.BALANCED;look.selectTable(slot);look.finishControls(0,false);
        Panel[] bank=new Panel[slot+1];bank[slot]=skipper;
        byte[] raw=look.renderColor(p,bank,Studio.PAPER);
        double previous=0;
        for(int q=0;q<6;q++){
            long R=0,G=0,B=0,n=0;
            for(int y=25;y<h-25;y++)for(int x=q*50+8;x<q*50+42;x++){
                int i=y*w+x,ink=Vision.ink(raw,i),c=Studio.PAPER[ink];
                assert p[i]==Photo.palette[ink];
                R+=c>>16&255;G+=c>>8&255;B+=c&255;n++;
            }
            double light=(54*R+183*G+19*B)/(256.*n);
            if(q>0)assert light-previous>2&&light-previous<12:"crimson relief flattened or discontinuous";
            if(q==0)assert Math.abs(B-G)/(double)n<3:"dark crimson shifted blue";
            previous=light;
        }
    }
    public static void main(String[] args)throws Exception{
        Panel standard=Prism.base(),skipper=Skipper.table();
        assert skipper==Skipper.table()&&skipper!=standard;
        byte[] data;
        try(InputStream in=Skipper.class.getResourceAsStream("skipper.bin")){data=in.readAllBytes();}
        assert Arrays.equals(data,skipper.exportCameraLut()):"Roundtrip must preserve sampling flags";
        for(int j=0;j<6;j++)for(int k=0;k<3;k++)assert skipper.component(j,k)==standard.component(j,k);
        int changed=0;
        for(int i=0;i<CameraLut.CELLS;i++){
            assert skipper.choose(i)==standard.choose(i):"Selector changed";
            assert skipper.mapped(Ultra.rgb(node(i>>12),node(i>>6&63),node(i&63)))==skipper.node(i):"Node drift";
            if(skipper.node(i)!=standard.node(i))changed++;
        }
        assert changed>200000;
        Random rng=new Random(5721);
        for(int i=0;i<100000;i++){
            int c=0xff000000|rng.nextInt(1<<24);
            assert skipper.mapped(c)==interpolate(skipper,c):"Non-node interpolation mismatch";
        }
        int prev=-1;
        for(int i=0;i<256;i++){
            int c=skipper.mapped(Ultra.rgb(i,i,i));
            assert Cartoon.spread(c>>16&255,c>>8&255,c&255)<=2;
            assert Quality.luma(c)>=prev;prev=Quality.luma(c);
        }
        assert skipper.mapped(0xff000000)==0xff000000&&skipper.mapped(0xffffffff)==0xffffffff;
        assert skipper.brightness(-15).mapped(0xff000000)==0xff000000;
        assert skipper.brightness(15).mapped(0xffffffff)==0xffffffff;
        assert skipper.brightness(10).mapped(0xff808080)!=skipper.mapped(0xff808080);
        int slot=SpectraLooks.slot(Skipper.ID);
        assert slot==SpectraLooks.names.length+8&&SpectraLooks.slot(39)==slot-1;
        assert SpectraLooks.slot(35)==SpectraLooks.names.length+3;
        Panel imported=Panel.dawn();
        for(DerivedTableBank bank:new DerivedTableBank[]{
                new DerivedTableBank(null,null),
                new DerivedTableBank(DerivativeTableCheck.camera(),imported)}){
            Panel parent=bank.base;
            PanelBank initial=bank.bank(0,false);
            assert initial.panels[slot]==null;
            PanelBank next=bank.bank(slot,false);
            assert next.panels[slot]==skipper;
            assert SpectraLooks.label(slot,next.panels).equals("Skipper");
            assert bank.base==parent&&next.generation==initial.generation;
            assert next.panels[0]==skipper;
            assert bank.bank(6,false).panels[6].styles[0]==parent;
        }
        Panel[] tables=new DerivedTableBank(null,null).bank(slot,false).panels;
        for(Profile profile:new Profile[]{Profile.STANDARD,Profile.ANIME,Profile.MANGA}){
            int[] input=new int[120*160];
            for(int i=0;i<input.length;i++){
                int y=i/120,x=i%120;
                input[i]=x<2?0xff000000:x>=118?0xffffffff:
                    Ultra.rgb(Math.min(255,30+y+x/3),20+y,Math.min(255,39+y+x/4));
            }
            Look look=new Look();Look.frameDefault(look,true);
            look.auto=false;look.mode=Look.REGIONAL;look.profile=profile;look.selectTable(slot);
            look.tableBrightness=0;look.strength=100;
            int[] proof=input.clone();
            byte[] a=look.renderColor(proof,tables,Studio.PAPER);
            byte[] b=look.renderColor(input.clone(),tables,Studio.PAPER);
            assert Arrays.equals(a,b)&&a.length==input.length/2;
            for(int i=0;i<proof.length;i++)assert proof[i]==Photo.palette[Vision.ink(a,i)];
            Panel importedTable=CameraLut.imported(data);
            Panel[] importedSlots=tables.clone();importedSlots[slot]=importedTable;
            assert Arrays.equals(a,look.renderColor(input.clone(),importedSlots,Studio.PAPER));
        }
        checkSkinAndRose(skipper);
        checkCrimsonDetail(skipper);
        System.out.println("Skipper: all 262144 nodes and selectors, 100000 interpolated inputs, monotone greys, independent banks, brightness, Regional import equivalence, pale skin, blush, rose, true red and crimson relief passed");
    }
}
