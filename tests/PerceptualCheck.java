package org.openreflection.handoff;
import java.util.*;

class PerceptualCheck {
    public static void main(String[] args){
        int w=300,h=400;
        int[] p=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int c=x<100?Ultra.rgb(255*y/h,255*y/h,255*y/h):
                  x<200?Ultra.rgb(130+120*y/h,40+110*y/h,189):Ultra.rgb(250,158+64*y/h,206);
            p[y*w+x]=x==150?0xff000000:c;
        }
        int[] seed=p.clone(),opt=p.clone();
        Regional.raster(seed,100,70,false);
        byte[] raw=Perceptual.raster(opt,100,70,false);
        int edits=0;
        for(int i=0;i<p.length;i++){
            int code=(raw[i/2]>>((i&1)==0?4:0))&15;
            assert code<=6&&code!=4;
            assert opt[i]==Photo.palette[code==6?5:code==5?4:code];
            if(i%w==150)assert code==0;
            if(i%w<100)assert code<=1;
            if(seed[i]!=opt[i])edits++;
        }
        assert edits>0;
        assert Arrays.equals(raw,Perceptual.raster(p.clone(),100,70,false));
        for(byte b:Perceptual.raster(p.clone(),100,70,true))assert (b&0xee)==0;
        double score=ProofScore.score(p,opt,w,0,0,w,h);
        double base=ProofScore.score(p,seed,w,0,0,w,h);
        assert score>base : "Perceptual regression on gradient fixture";
        assert Math.abs(100-ProofScore.score(p,p,w,0,0,w,h))<.0001;
        assert score>ProofScore.score(p,new int[p.length],w,0,0,w,h);
        int[] other=opt.clone();Arrays.fill(other,0,w*100,-1);
        assert ProofScore.score(p,other,w,0,100,w,h)==ProofScore.score(p,opt,w,0,100,w,h);
        System.out.println("Gradient fixture: "+edits+" changes, adaptive "+base+" perceptual "+score);
        Panel[] tables=OpenInk.tables(null);
        Look v=new Look();v.mode=Look.PERCEPTUAL;v.auto=false;v.strength=100;
        for(int k=0;k<tables.length;k++){
            v.selectTable(k);
            byte[] a=v.renderColor(p.clone(),tables,Studio.PAPER);
            v.selectTable(-1);
            int[] b=p.clone();Look.applyTable(b,tables[k]);
            assert Arrays.equals(a,v.renderColor(b,tables,Studio.PAPER));
        }
        int[] full=new int[1920000];Random r=new Random(8);
        for(int i=0;i<full.length;i++)full[i]=r.nextInt()|0xff000000;
        assert Perceptual.raster(full,100,75,false).length==960000;
        System.out.println("Perceptual coverage, ranking, single lookup and full-size output passed");
    }
}
