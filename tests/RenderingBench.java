// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.*;
import java.nio.file.Files;
import java.io.File;

final class RenderingBench {
    static int scene(int k,int x,int y){
        int tone=y*255/400;
        switch(k){
            case 0:return x==150||y==240?0xff000000:x<150?0xffffdfcf:0xff9258ca;
            case 1:return Ultra.rgb(135+tone/2,80+tone/2,55+tone/2);
            case 2:return y<190?Ultra.rgb(65+tone,130+tone,230):Ultra.rgb(60,90+(x+y)%64,38);
            case 3:return (x+y)%19<2||x%87<2?0xff000000:0xffffffff;
            case 4:return Ultra.rgb(tone,x*255/300,255-tone);
            case 5:return y%20<11&&(x%9==0||y%10==0)?0xff000000:0xffffffff;
            default:return Ultra.rgb(90+x/2,38+tone/3,190+tone/5);
        }
    }
    public static void main(String[] args)throws Exception{
        String[] cases={"Anime","Portrait","Landscape","Manga","Gradient","Fine text","Magenta"};
        double[] floors={77,70,71,99.9,68,99.9,65};
        for(int k=0;k<cases.length;k++){
            int[] src=new int[120000];
            for(int i=0;i<src.length;i++)src[i]=scene(k,i%300,i/300);
            long start=System.nanoTime();
            int[] p=src.clone();
            Reflective.adapt(p,0);assert Arrays.equals(src,p);
            Reflective.adapt(p,55);
            byte[] raw=Regional.smart(p,100,85,k==3||k==5,k==0,false);
            long elapsed=System.nanoTime()-start;
            Runtime vm=Runtime.getRuntime();
            System.out.printf(Locale.ROOT,"%s 300x400: %.1f ms, JVM heap in use %.1f MiB%n",
                cases[k],elapsed/1e6,(vm.totalMemory()-vm.freeMemory())/1048576.0);
            for(int i=0;i<p.length;i++){
                assert p[i]==Photo.palette[Vision.ink(raw,i)];
                if(k==3||k==5)assert p[i]==src[i];
                if(k==0&&i%300==150)assert p[i]==0xff000000;
            }
            double score=ProofScore.score(src,p,300,0,0,300,400);
            System.out.printf("%s %.2f%n",cases[k],score);
            assert score>=floors[k]:cases[k];
        }
        int[] image=Studio.preview(LabSheet.chart(),Studio.PAPER);
        Finder.Result shot=Finder.find(image,1200,1600);
        assert shot!=null&&CalibrationFit.fit(shot,image,1200,1600).length==51;
        RenderReport r=new RenderReport(image,LabSheet.chart());
        assert Arrays.stream(r.counts).sum()==image.length&&r.changes>0;
        File dir=Files.createTempDirectory("tiles").toFile();
        String id="123456789123456";
        FileMemo memo=new FileMemo(dir,id,new HashMap<>(),Studio.PAPER);
        byte[] data=new byte[9600];memo.write(data);assert Arrays.equals(data,memo.load());
        FileMemo.remove(dir,id);assert memo.load()==null;
        new File(dir,"tiles").delete();dir.delete();
    }
}
