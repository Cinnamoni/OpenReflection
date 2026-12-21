// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Accepts only a sufficiently large, steady, fully visible chart. No camera dependencies. */
final class AutoChartCapture {
    enum State { SEARCHING, FRAME, SETTLING, HOLD_STEADY, READY }
    private static final long MIN_STABLE_MS=450, MAX_GAP_MS=1600;
    private static final float MOTION=.018f;
    private float[] anchor;
    private long first,last;
    private int observations;

    void reset(){anchor=null;observations=0;}

    State observe(float[] corners,int w,int h,boolean settled,long now){
        if(corners==null||corners.length!=8||w<=0||h<=0){
            reset();return State.SEARCHING;
        }
        float[] xy=new float[8];
        double area=0;
        for(int i=0;i<4;i++){
            float x=corners[2*i]/w,y=corners[2*i+1]/h;
            if(!Float.isFinite(x)||!Float.isFinite(y)||x<.012f||x>.988f||y<.012f||y>.988f){
                reset();return State.FRAME;
            }
            xy[2*i]=x;xy[2*i+1]=y;
        }
        for(int i=0;i<4;i++){
            int j=(i+1)%4;
            area+=xy[2*i]*xy[2*j+1]-xy[2*j]*xy[2*i+1];
        }
        if(Math.abs(area)*.5<.16){reset();return State.FRAME;}
        if(!settled){reset();return State.SETTLING;}
        if(anchor==null||now<=last||now-last>MAX_GAP_MS||!samePosition(anchor,xy)){
            anchor=xy;first=now;observations=0;
        }
        last=now;observations++;
        return observations>=3&&now-first>=MIN_STABLE_MS?State.READY:State.HOLD_STEADY;
    }

    // Finder can return a different start corner after a partial colour fit.
    // Check cyclic and reversed orders without mistaking them for camera motion.
    private static boolean samePosition(float[] a,float[] b){
        for(int turn=0;turn<4;turn++)for(int dir:new int[]{1,-1}){
            boolean close=true;
            for(int i=0;i<4;i++){
                int k=(turn+dir*i+4)%4;
                float dx=a[2*i]-b[2*k],dy=a[2*i+1]-b[2*k+1];
                if(dx*dx+dy*dy>MOTION*MOTION){close=false;break;}
            }
            if(close)return true;
        }
        return false;
    }
}
