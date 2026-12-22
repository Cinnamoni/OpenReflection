// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

import java.util.Arrays;

/** Optional six-ink adaptations of established spatial dithering techniques. */
final class ExperimentalDither {
    static final int FIRST=108;
    static final String[] names={"Riemersma","Heckbert","Burkes","Sierra-2","Arithmetic ADD",
        "Arithmetic XOR","Interleaved Gradient Noise","Dot Diffusion","Direct Search","TPDF"};
    static boolean valid(int mode){return mode>=FIRST&&mode<FIRST+names.length;}
    static String name(int mode){return names[mode-FIRST];}

    private static final int[] HECKBERT={1,0,3,0,1,3,1,1,2};
    private static final int[] BURKES={1,0,8,2,0,4,-2,1,2,-1,1,4,0,1,8,1,1,4,2,1,2};
    private static final int[] SIERRA2={1,0,4,2,0,3,-2,1,1,-1,1,2,0,1,3,1,1,2,2,1,1};
    private static final int[] DOT_CLASSES={
        34,48,40,32,29,15,23,31,42,58,56,53,21,5,7,10,50,62,61,45,13,1,2,18,38,46,54,37,25,17,9,26,
        28,14,22,30,35,49,41,33,20,4,6,11,43,59,57,52,12,0,3,19,51,63,60,44,24,16,8,27,39,47,55,36};
    private static final int[] DOT_ORDER=new int[64];
    static {for(int i=0;i<64;i++)DOT_ORDER[DOT_CLASSES[i]]=i;}
    private static final int[] KERNEL={1,2,1,2,4,2,1,2,1};
    private final int w,h,mode,edge;
    private final float power;
    private final boolean mono,smart;
    private final int[] source,target;
    private final byte[] ids;
    private final Panel panel;
    private final float[][] inks=new float[6][3];
    private final float[] color=new float[3];

    private ExperimentalDither(int[] pixels,int[] target,Panel panel,int mode,int strength,int edge,boolean mono,boolean smart){
        this.source=pixels;this.target=target;this.panel=panel;this.mode=mode-FIRST;
        this.edge=edge;this.mono=mono;this.smart=smart;power=Math.max(0,Math.min(100,strength))/100f;
        w=FrameTools.width(pixels);h=pixels.length/w;
        ids=new byte[pixels.length];
        for(int i=0;i<6;i++)for(int k=0;k<3;k++)inks[i][k]=panel.component(i,k);
    }
    static byte[] raster(int[] pixels,Panel selected,int mode,int strength,int edge,boolean mono,boolean smart){
        if(!valid(mode))throw new IllegalArgumentException("Unknown experimental dither");
        int[] target=pixels.clone();
        Panel panel;int[] guide=pixels;
        if(selected!=null&&selected.hasCameraInkCoordinates()&&selected.styles==null){
            for(int i=0;i<target.length;i++){
                if((i&4095)==0)FrameTools.checkpoint(0);
                target[i]=selected.linearCameraTarget(target[i]);
            }
            panel=selected;
        }else{
            Look.applyTable(target,selected);
            panel=Panel.mappedTargets();
            guide=target;
        }
        ExperimentalDither job=new ExperimentalDither(guide,target,panel,mode,strength,edge,mono,smart);
        job.render();
        // Keep native wire packing and the public preview palette consistent.
        return ExtraDither.pack(pixels,job.ids);
    }
    private static float clip(float a){return Math.max(0,Math.min(255,a));}
    private static int channel(int c,int m){return c>>(16-8*m)&255;}
    private static float fract(double v){return (float)(v-Math.floor(v));}
    private float localPower(int i){
        if(!smart)return power;
        int light=Quality.luma(target[i]);
        return power*(.65f+.35f*Math.min(1,Math.min(light,255-light)/42f));
    }
    private int choose(int i,float r,float g,float b){
        r=clip(r);g=clip(g);b=clip(b);
        if(mono||SpectraRange.neutral(source[i])){
            float l=(54*r+183*g+19*b)/256f;
            if((source[i]&0xffffff)==0)l=0;
            if((source[i]&0xffffff)==0xffffff)l=255;
            Arrays.fill(color,l);
            return l>=127.5f?1:0;
        }
        color[0]=r;color[1]=g;color[2]=b;
        return panel.choose(((int)r>>2)<<12|((int)g>>2)<<6|((int)b>>2));
    }
    private int plain(int i){
        int c=target[i];return choose(i,channel(c,0),channel(c,1),channel(c,2));
    }
    private float gate(int i,int j){return edge==0?1:Quality.gate(source[i],source[j],edge)/100f;}
    private void render(){
        if(power==0){for(int i=0;i<ids.length;i++){if((i&4095)==0)FrameTools.checkpoint(0);ids[i]=(byte)plain(i);}return;}
        switch(mode){
            case 0:curve();break;
            case 1:diffuse(HECKBERT,8);break;
            case 2:diffuse(BURKES,32);break;
            case 3:diffuse(SIERRA2,16);break;
            case 4:case 5:case 6:screen();break;
            case 7:dot();break;
            case 8:diffuse(Render.kernels[0],16);search();break;
            case 9:triangular();break;
            default:throw new AssertionError();
        }
    }
    private void diffuse(int[] kernel,int divisor){
        float[] row=new float[3*(w+4)],next=new float[row.length];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            // These three are the traditional raster-scan kernels; mirroring is deliberately
            // left to the existing serpentine modes.
            for(int x=0;x<w;x++){
                int i=y*w+x,q=3*(x+2),c=target[i],n=choose(i,channel(c,0)+row[q],
                    channel(c,1)+row[q+1],channel(c,2)+row[q+2]);ids[i]=(byte)n;
                float level=localPower(i);
                for(int j=0;j<kernel.length;j+=3){
                    int dx=kernel[j],dy=kernel[j+1];
                    if(x+dx<0||x+dx>=w||y+dy>=h)continue;
                    float f=level*kernel[j+2]/divisor*gate(i,i+dx+dy*w);
                    float[] dest=dy==0?row:next;
                    for(int k=0;k<3;k++)dest[q+3*dx+k]+=f*(color[k]-inks[n][k]);
                }
            }
            float[] swap=row;row=next;next=swap;Arrays.fill(next,0);
        }
    }
    // Hilbert path with exponentially weighted recent quantization errors.
    private void curve(){
        int side=1;while(side<Math.max(w,h))side*=2;
        float[] weights=new float[16];float sum=0;
        float[][] errors=new float[16][3];int head=0,previous=-1;
        float[] v=new float[3];
        for(int k=0;k<16;k++){weights[k]=(float)Math.pow(16,-k/15.0);sum+=weights[k];}
        for(int k=0;k<16;k++)weights[k]/=sum;
        for(int d=0;d<side*side;d++){
            if((d&4095)==0)FrameTools.checkpoint(0);
            int x=0,y=0,t=d;
            for(int step=1;step<side;step*=2){
                int rx=t/2&1,ry=(t^rx)&1;
                if(ry==0){if(rx==1){x=step-1-x;y=step-1-y;}int swap=x;x=y;y=swap;}
                x+=step*rx;y+=step*ry;t/=4;
            }
            if(x>=w||y>=h)continue;
            int i=y*w+x,c=target[i];float f=localPower(i)*(previous<0?0:gate(previous,i));
            for(int j=0;j<3;j++){
                float a=channel(c,j);
                for(int k=0;k<16;k++)a+=f*weights[k]*errors[(head+15-k)&15][j];
                v[j]=a;
            }
            int n=choose(i,v[0],v[1],v[2]);ids[i]=(byte)n;
            for(int k=0;k<3;k++)errors[head][k]=color[k]-inks[n][k];
            head=(head+1)&15;previous=i;
        }
    }
    // Spatial ranks adapted to pigment proportions instead of quantizing R,G,B separately.
    private void screen(){
        int[] tiny={0xff000000,0xff000000,0xff000000,0xff000000};
        RegionalMixture mix=new RegionalMixture(tiny,tiny,2,Regional.DEFAULT_CUTOFF,panel,false,0,true);
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            for(int x=0;x<w;x++){
                int i=y*w+x,c=target[i];
                if(Regional.GrayNoise.at(x+47,y+13)>=localPower(i)){ids[i]=(byte)plain(i);continue;}
                float r=mode==4?((x+236*y)*119&255)/256f:
                    mode==5?((x^(149*y))*1234&511)/512f:fract(52.9829189*fract(.06711056*x+.00583715*y));
                int ink=(mono||SpectraRange.neutral(source[i]))?(Quality.luma(c)/255f>r?1:0):mix.rankPick(c,r);
                ids[i]=(byte)(ink<0?plain(i):ink);
            }
        }
    }
    private void triangular(){
        // Digital audio's triangular-PDF noise adapted to a three-component pigment selector.
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);
            for(int x=0;x<w;x++){
                int i=y*w+x,c=target[i];float f=64*localPower(i);
                ids[i]=(byte)choose(i,channel(c,0)+tri(x,y,0)*f,channel(c,1)+tri(x,y,1)*f,channel(c,2)+tri(x,y,2)*f);
            }
        }
    }
    private static float tri(int x,int y,int k){
        return (PrintDither.random(x+113*k,y+37*k)+PrintDither.random(x+55+71*k,y+103+97*k)-255)/255f;
    }
    private void dot(){
        float[] residual=new float[3*ids.length];
        for(int rank=0;rank<64;rank++){
            FrameTools.checkpoint(rank);
            int r=DOT_ORDER[rank];
            for(int y=r/8;y<h;y+=8){
                FrameTools.checkpoint(0);
                for(int x=r%8;x<w;x+=8){
                    int i=y*w+x,q=3*i,c=target[i],n=choose(i,channel(c,0)+residual[q],
                        channel(c,1)+residual[q+1],channel(c,2)+residual[q+2]);ids[i]=(byte)n;
                    int sum=0;
                    for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++){
                        int nx=x+dx,ny=y+dy;
                        if(later(rank,nx,ny))sum+=dx*dy==0?2:1;
                    }
                    if(sum==0)continue;
                    float f=localPower(i)/sum;
                    for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++){
                        int nx=x+dx,ny=y+dy;if(!later(rank,nx,ny))continue;
                        int j=ny*w+nx;float weight=f*(dx*dy==0?2:1)*gate(i,j);
                        for(int k=0;k<3;k++)residual[3*j+k]+=weight*(color[k]-inks[n][k]);
                    }
                }
            }
        }
    }
    private boolean later(int rank,int x,int y){
        return x>=0&&x<w&&y>=0&&y<h&&DOT_CLASSES[(y&7)*8+(x&7)]>rank;
    }
    // Six-state direct search (toggle-only) initialized by diffusion. Optimize
    // small perceived RGB neighborhoods rather than repeatedly quantizing the original.
    private void search(){
        if(w<5||h<5)return;
        float[] blurred=new float[3*ids.length];
        for(int y=1;y<h-1;y++){
            FrameTools.checkpoint(y);
            for(int x=1;x<w-1;x++){
                int q=3*(y*w+x);
                for(int j=0;j<9;j++){
                    int i=(y+j/3-1)*w+x+j%3-1,c=target[i];float k=KERNEL[j]/16f;
                    for(int m=0;m<3;m++)blurred[q+m]+=k*(inks[ids[i]][m]-channel(c,m));
                }
            }
        }
        for(int pass=0;pass<2;pass++)for(int y=2;y<h-2;y++){
            FrameTools.checkpoint(y);
            int dir=(y+pass)%2==0?1:-1;
            for(int x=dir==1?2:w-3;x>=2&&x<w-2;x+=dir){
                int i=y*w+x,old=ids[i],best=old;float r=0,g=0,b=0,min=0;
                int c=source[i]&0xffffff;
                if(edge>0&&Math.min(Math.min(gate(i,i-1),gate(i,i+1)),Math.min(gate(i,i-w),gate(i,i+w)))<.5f)continue;
                if(c==0||c==0xffffff||Regional.GrayNoise.at(x+19*pass,y+31)>=localPower(i))continue;
                for(int j=0;j<9;j++){
                    int at=3*((y+j/3-1)*w+x+j%3-1);float k=KERNEL[j]/16f;
                    r+=k*blurred[at];g+=k*blurred[at+1];b+=k*blurred[at+2];
                }
                boolean neutral=mono||SpectraRange.neutral(source[i]);
                for(int n=0;n<(neutral?2:6);n++){
                    float dr=inks[n][0]-inks[old][0],dg=inks[n][1]-inks[old][1],db=inks[n][2]-inks[old][2];
                    float delta=2*(r*dr+g*dg+b*db)+36f/256*(dr*dr+dg*dg+db*db);
                    if(delta<min){min=delta;best=n;}
                }
                if(best==old)continue;
                for(int j=0;j<9;j++){
                    int at=3*((y+j/3-1)*w+x+j%3-1);float k=KERNEL[j]/16f;
                    for(int m=0;m<3;m++)blurred[at+m]+=k*(inks[best][m]-inks[old][m]);
                }
                ids[i]=(byte)best;
            }
        }
    }
}
