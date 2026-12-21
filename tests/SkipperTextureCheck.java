// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.*;

final class SkipperTextureCheck {
    private static int width=600,height=800;
    static double luma(int c){return ((c>>16&255)*54+(c>>8&255)*183+(c&255)*19)/256.;}
    static int colour(Panel p,int n){return Ultra.rgb(p.component(n,0),p.component(n,1),p.component(n,2));}
    static Look look(int slot){
        Look l=new Look();
        l.profile=Profile.ANIME;l.mode=Look.REGIONAL;l.auto=false;l.selectTable(slot);
        return l;
    }
    static int[] scene(boolean green,boolean rotate){
        int w=width,h=height;
        int[] src=new int[w*h];
        int[] colours={0xffb1a0c6,0xff9faec9,0xffcb9f96,0xffb5a8b0,0xff70617e};
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int c=colours[Math.min(colours.length-1,5*y/h)];
            if(green){
                int t=rotate?x*255/(w-1):y*255/(h-1);
                int warm=x*17/w;
                c=Ultra.rgb(21+t*141/255+warm,48+t*186/255,29+t*141/255+warm/2);
            }
            if(x==w/2||x==w/2+1||x==w/2+2)c=0xff0c1117;
            if(!green&&x<w/10&&y<h/8)c=0xffffffff;
            src[y*w+x]=c;
        }
        return src;
    }
    // Horizontal structure: RMS of row error after removing a 25-row
    // baseline, with averages taken over stretches of 192 columns.
    static double rows(byte[] raw,int[] target,Panel panel){
        double[] ink=new double[6];
        for(int n=0;n<6;n++)ink[n]=luma(colour(panel,n));
        int w=width,h=height,count=0;
        double rss=0;
        for(int x0:new int[]{16,w/2+16}){
            double[] e=new double[h];
            for(int y=0;y<h;y++)for(int x=x0;x<x0+192;x++){
                int i=y*w+x;e[y]+=ink[Vision.ink(raw,i)]-luma(target[i]);
            }
            for(int y=12;y<h-12;y++){
                double local=0;
                for(int yy=y-12;yy<=y+12;yy++)local+=e[yy]/25;
                double delta=(e[y]-local)/192;
                rss+=delta*delta;count++;
            }
        }
        return Math.sqrt(rss/count);
    }
    // Low-frequency luma texture: RMS in sliding 8x8 neighborhoods, avoiding
    // soft transition margins and all artificial separators in the fixture.
    static double flat(byte[] raw,int[] target,Panel panel){
        int w=width,h=height,n=0;double rss=0;
        double[] ink=new double[6];
        for(int k=0;k<6;k++)ink[k]=luma(colour(panel,k));
        for(int y=24;y<h-24;y+=3)for(int x=75;x<w-24;x+=3){
            if(y%(h/5)<14||y%(h/5)>h/5-14||Math.abs(x-w/2)<14)continue;
            double e=0;
            for(int i=y-4;i<y+4;i++)for(int j=x-4;j<x+4;j++){
                int at=i*w+j;e+=ink[Vision.ink(raw,at)]-luma(target[at]);
            }
            rss+=e*e/4096;n++;
        }
        return Math.sqrt(rss/n);
    }
    // Long same-ink diagonals, a proxy for worm/serpentine texture. Average
    // four orientations to avoid favoring one direction or scan parity.
    static double runs(byte[] raw){
        int n=0,runs=0,w=width,h=height;
        for(int y=32;y<h-32;y++)for(int x=75;x<w-32;x++){
            if(y%(h/5)<18||y%(h/5)>h/5-18||Math.abs(x-w/2)<24)continue;
            int i=y*w+x,ink=Vision.ink(raw,i);
            for(int d:new int[]{1,w,w-1,w+1}){
                int k=1;
                while(k<5&&Vision.ink(raw,i+k*d)==ink)k++;
                if(k==5)runs++;n++;
            }
        }
        return 100.*runs/n;
    }

    static void check(Panel panel,int slot,String name,boolean green,boolean rotate){
        int[] src=scene(green,rotate),old=src.clone(),target=src.clone();
        Look.applyTable(old,panel);
        for(int i=0;i<target.length;i++)target[i]=panel.smoothGreenMapped(target[i]);
        Look l=look(slot);
        byte[] before=Regional.editor(old,l,false);
        Panel[] bank=new Panel[slot+1];bank[slot]=panel;
        int[] got=src.clone();
        byte[] after=l.renderColor(got,bank,Studio.PAPER);
        assert Arrays.equals(after,l.renderColor(src.clone(),bank,Studio.PAPER));
        int changed=0;
        for(int i=0;i<got.length;i++){
            int x=i%width,n=Vision.ink(after,i);
            assert got[i]==Photo.palette[n];
            if((x>=width/2&&x<=width/2+2)||src[i]==0xffffffff)
                assert Vision.ink(before,i)==n:"damaged linework or paper white";
            if(Vision.ink(before,i)!=n)changed++;
        }
        assert changed>0;
        if(green){
            double a=rows(before,target,panel),b=rows(after,target,panel);
            assert b<a*.75:"Visible horizontal structure did not drop";
            System.out.printf(Locale.ROOT,"%s %s green row RMS: %.3f -> %.3f%n",name,rotate?"horizontal":"vertical",a,b);
        }else{
            double a=flat(before,target,panel),b=flat(after,target,panel);
            double r0=runs(before),r1=runs(after);
            assert b<a&&r1<r0*.92:"Flat fields did not become smoother";
            System.out.printf(Locale.ROOT,"%s flat luma RMS: %.3f -> %.3f; 5-dot runs %.2f%% -> %.2f%%%n",name,a,b,r0,r1);
        }
    }
    public static void main(String[] args)throws Exception{
        if(args.length>1&&args[1].equals("--native")){width=1200;height=1600;}
        Panel bundled=Skipper.table();
        for(boolean green:new boolean[]{false,true})check(bundled,SpectraLooks.slot(Skipper.ID),"Bundled",green,false);
        if(args.length>0){
            Panel imported=CameraLut.imported(Files.readAllBytes(Path.of(args[0])));
            for(boolean green:new boolean[]{false,true})check(imported,SpectraLooks.slot(35),"Imported",green,false);
            check(imported,SpectraLooks.slot(35),"Imported",true,true);
        }
    }
}
