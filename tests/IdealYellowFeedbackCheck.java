// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
import java.util.concurrent.atomic.AtomicInteger;
final class IdealYellowFeedbackCheck {
    private static void require(boolean condition,String message){if(!condition)throw new AssertionError(message);}
    private static byte[] fill(int[] p,int ink,int isolatedYellow){
        byte[] packed=new byte[p.length/2];
        for(int i=0;i<p.length;i++){
            int chosen=isolatedYellow>0&&i%isolatedYellow==0?2:ink;
            p[i]=Photo.palette[chosen];
            packed[i/2]|=(byte)(Photo.codes[chosen]<<((i&1)==0?4:0));
        }
        return packed;
    }
    public static void main(String[] args){
        require(IdealYellowGrid.data()!=null,"independent mixture resource loads");
        int w=120,h=160;
        int[] p=new int[w*h];Arrays.fill(p,Studio.PAPER[0]);
        AtomicInteger attempts=new AtomicInteger();
        byte[] raw=IdealYellowFeedback.select(p,x->fill(x,0,0),x->{attempts.incrementAndGet();return fill(x,0,0);});
        require(attempts.get()==0,"clean shadow must retain exact parent without a trial");
        require(Vision.ink(raw,0)==0,"clean shadow stays black");
        Arrays.fill(p,Studio.PAPER[0]);
        raw=IdealYellowFeedback.select(p,x->fill(x,0,9),x->{attempts.incrementAndGet();return fill(x,1,0);});
        require(attempts.get()==1&&Vision.ink(raw,0)==2&&p[0]==Photo.palette[2],"reject white-speck replacement and retain parent pixels");
        Arrays.fill(p,Studio.PAPER[0]);
        raw=IdealYellowFeedback.select(p,x->fill(x,0,9),x->fill(x,0,0));
        require(Vision.ink(raw,0)==0&&p[0]==Photo.palette[0],"accept improved yellow-free shadow");
        Arrays.fill(p,0xffd5af42);attempts.set(0);
        raw=IdealYellowFeedback.select(p,x->fill(x,2,0),x->{attempts.incrementAndGet();return fill(x,0,0);});
        require(attempts.get()==0&&Vision.ink(raw,0)==2,"preserve true gold");
        System.out.println("Ideal yellow feedback preserves parent, rejects new bright spots, and retains real gold.");
    }
}
