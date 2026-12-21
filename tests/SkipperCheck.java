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
        Panel official=DerivativeTableCheck.officialFixture(),imported=Panel.dawn();
        for(DerivedTableBank bank:new DerivedTableBank[]{
                new DerivedTableBank(null,null,null),
                new DerivedTableBank(DerivativeTableCheck.camera(),null,imported),
                new DerivedTableBank(DerivativeTableCheck.camera(),official,imported)}){
            Panel parent=bank.base;
            PanelBank initial=bank.bank(0,false);
            assert initial.panels[slot]==null;
            PanelBank next=bank.bank(slot,false);
            assert next.panels[slot]==skipper;
            assert SpectraLooks.label(slot,next.panels).equals("Skipper");
            assert bank.base==parent&&next.generation==initial.generation;
            assert next.panels[0]==standard;
            assert bank.bank(6,false).panels[6].styles[0]==parent;
        }
        Panel[] tables=new DerivedTableBank(null,null,null).bank(slot,false).panels;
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
        System.out.println("Skipper: all 262144 nodes and selectors, 100000 interpolated inputs, monotone greys, independent banks, brightness and Regional import equivalence passed");
    }
}
