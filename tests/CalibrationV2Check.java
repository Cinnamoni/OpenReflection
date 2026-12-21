// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
import java.util.HashSet;

final class CalibrationV2Check {
    public static void main(String[] args){
        int[][] shots=new int[2][],samples=new int[2][];
        for(int page=0;page<2;page++){
            int[] p=shots[page]=Studio.preview(CalibrationSheet.chart(page),Studio.PAPER);
            Finder.Result f=Finder.find(p,1200,1600);
            assert f!=null&&f.page==page&&f.colors.length==51:f==null?"missing":f.page+" "+f.message+" "+Arrays.toString(f.quality);
            assert f.points.length==120&&f.confidence.length==60;
            assert Arrays.equals(Arrays.copyOf(f.colors,6),Studio.PAPER);
            samples[page]=f.colors;
            int[] turned=new int[p.length];
            for(int i=0;i<p.length;i++)turned[i]=p[p.length-1-i];
            Finder.Result rotated=Finder.find(turned,1200,1600);
            assert rotated!=null&&rotated.page==page&&rotated.colors.length==51;
            FinderCheck.chart=p;
            for(double angle:new double[]{.15,-.35,Math.PI/2}){
                int[] tilted=FinderCheck.shot(1150,1150,angle,.49,.12,5);
                Finder.Result perspective=Finder.find(tilted,1150,1150);
                assert perspective!=null&&perspective.page==page&&perspective.colors.length==51:
                    perspective==null?"No V2 markers":perspective.message+" "+Arrays.toString(perspective.quality);
            }
            int[] shade=p.clone();
            for(int y=0;y<1600;y++)for(int x=0;x<1200;x++){
                int c=p[y*1200+x],out=0xff000000;
                double gain=.82+.24*x/1199.+.10*y/1599.;
                for(int s=0;s<=16;s+=8)out|=CalibrationSheet.encoded(CalibrationSheet.LINEAR[Ultra.ch(c,s)]*gain)<<s;
                shade[y*1200+x]=out;
            }
            Finder.Result compensated=Finder.find(shade,1200,1600);
            assert compensated!=null&&compensated.page==page&&compensated.colors.length==51:compensated==null?"missing":compensated.message;
            for(int i=0;i<51;i++)assert Cartoon.distance(compensated.colors[i],f.colors[i])<24:i;
        }
        int[] merged=CalibrationSheet.combine(samples[0],samples[1]);
        assert merged.length==96&&DerivedTableBank.validSamples(merged);
        assert Arrays.equals(Arrays.copyOf(merged,51),samples[0]);
        HashSet<String> distinct=new HashSet<>();
        for(int n=0;n<96;n++){
            int[] r=CalibrationSheet.RECIPES[n];
            assert Arrays.stream(r).sum()==8;
            assert distinct.add(Arrays.toString(r)):n;
            int[] ids=new int[3];int i=0;
            for(int k=0;k<6;k++)if(r[k]>0)ids[i++]=k;
            if(n>=51){
                for(int s=0;s<=16;s+=8)
                    assert LabSheet.mix(merged,ids[0],ids[1],ids[2],r[ids[0]],r[ids[1]],r[ids[2]],s)==Ultra.ch(merged[n],s);
            }
        }
        int[] glare=shots[0].clone();
        // Large localized bright region within a mixture patch must never pass.
        for(int y=CalibrationSheet.cy(20)-42;y<CalibrationSheet.cy(20);y++)
            Arrays.fill(glare,y*1200+CalibrationSheet.cx(20)-60,y*1200+CalibrationSheet.cx(20)+60,0xffffffff);
        Finder.Result rejected=Finder.find(glare,1200,1600);
        assert rejected!=null&&rejected.page==0&&rejected.colors.length<51;
        int[] inconsistent=samples[1].clone();inconsistent[3]=0xff505060;
        try{CalibrationSheet.combine(samples[0],inconsistent);throw new AssertionError("Mismatched shots accepted");}
        catch(IllegalArgumentException expected){}
        int[] changed=merged.clone();
        for(int i=51;i<96;i++)changed[i]=Ultra.rgb(70,130,90);
        OpenInk first=new OpenInk(merged),other=new OpenInk(changed);
        boolean differs=false;
        for(int r=32;r<256;r+=32)for(int g=32;g<256;g+=32)for(int b=32;b<256;b+=32)
            differs|=first.target(r,g,b)!=other.target(r,g,b);
        assert differs:"Triple calibrations must influence My Frame";
        new InkThree(merged);
        Panel parent=Prism.base();
        Panel measured=parent.cameraTable(merged),altered=parent.cameraTable(changed);
        boolean gridDiffers=false;
        for(int i=0;i<262144;i+=443)gridDiffers|=measured.node(i)!=altered.node(i);
        assert gridDiffers;
        DerivedTableBank bank=new DerivedTableBank(merged,null,null);
        assert bank.baseName.equals("My Frame");
        assert bank.bank(1,false).panels[1].node(80000)==bank.base.derive(1).node(80000);
        System.out.println("V2 chart IDs, 120 patches, 96 recipes, rotation, lighting, glare and Professional model passed");
    }
}
