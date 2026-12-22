// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
import java.util.Random;

/** Exact parity with the old eager style arithmetic, with both sampling policies. */
final class DeferredTableCheck {
    static void check(Panel parent,int style){
        Panel eager=parent.style(style,null),lazy=parent.derive(style);
        Random rng=new Random(style+173);
        for(int i=0;i<262144;i+=37)assert eager.node(i)==lazy.node(i):"node "+style+" "+i;
        for(int i=0;i<5000;i++){
            int c=rng.nextInt()|0xff000000;
            assert eager.mapped(c)==lazy.mapped(c):"mapped "+style+" "+Integer.toHexString(c);
            assert eager.linearCameraTarget(c)==lazy.linearCameraTarget(c);
            assert eager.target(c,1)==lazy.target(c,1);
        }
        Panel dense=lazy.prepareForRaster(1920000);
        for(int i=0;i<5000;i++){
            int c=rng.nextInt()|0xff000000;
            assert dense.mapped(c)==eager.mapped(c);
            assert dense.linearCameraTarget(c)==lazy.linearCameraTarget(c);
        }
        // The logical data hash is stable independent of how many nodes were cached.
        assert eager.contentIdentity().equals(lazy.contentIdentity());
        assert eager.contentIdentity().equals(dense.contentIdentity());
        Panel a=eager.brightness(9),b=lazy.brightness(9).prepareForRaster(1920000);
        for(int i=0;i<1000;i++){int c=rng.nextInt()|0xff000000;assert a.mapped(c)==b.mapped(c);}
    }
    public static void main(String[] args)throws Exception{
        Panel p=Prism.base(),camera=Skipper.table(),plus=Panel.standardPlus(null);
        for(Panel parent:new Panel[]{p,camera,plus})for(int style:new int[]{1,3,7,10,12})check(parent,style);
        Panel[] children=new Panel[6];children[0]=p;
        for(int j=1;j<=5;j++)children[j]=p.derive(j);
        Panel adaptive=Panel.adaptive(children);
        double[] weights=new double[6];
        for(int i=0;i<262144;i+=53){
            int r=(i>>12)*255/63,g=(i>>6&63)*255/63,b=(i&63)*255/63;
            assert adaptive.node(i)==AdaptiveColour.mixNode(children,i,r,g,b,weights);
        }
        Panel promoted=adaptive.prepareForRaster(1920000);
        for(int i=0;i<262144;i+=53)assert adaptive.node(i)==promoted.node(i);
        Panel concurrent=p.derive(12),reference=p.style(12,null);
        java.util.concurrent.atomic.AtomicReference<Throwable> failure=new java.util.concurrent.atomic.AtomicReference<>();
        Thread reader=new Thread(()->{
            try{Random random=new Random(793);for(int i=0;i<50000;i++){
                int c=random.nextInt()|0xff000000;assert concurrent.mapped(c)==reference.mapped(c);
            }}catch(Throwable t){failure.set(t);}
        });
        reader.start();Panel finished=concurrent.prepareForRaster(1920000);reader.join();
        assert failure.get()==null:failure.get();
        assert finished.contentIdentity().equals(reference.contentIdentity());
        Panel interrupted=p.derive(3);
        FrameTools.superseded.set(()->true);
        boolean cancelled=false;
        try{interrupted.prepareForRaster(1920000);}
        catch(java.util.concurrent.CancellationException expected){cancelled=true;}
        finally{FrameTools.superseded.remove();}
        assert cancelled;
        assert interrupted.prepareForRaster(1920000).contentIdentity().equals(p.style(3,null).contentIdentity());
        System.out.println("Deferred derivative nodes, interpolation, brightness, adaptive and dense promotion exact");
    }
}
