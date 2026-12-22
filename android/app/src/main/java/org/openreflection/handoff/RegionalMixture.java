// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;

/** Spatial separation of muted cool fills, using the existing normalized ink anchors. */
final class RegionalMixture {
    private static final int CHANNELS=5; // luma, followed by four independent ink coverages
    private static final int[] DX={1,-1,0,1,2,-2,-1,0,1,2};
    private static final int[] DY={0,1,1,1,0,1,2,2,2,1};
    // Luma keeps the existing Floyd-Steinberg footprint. Chroma spreads over two rows.
    private static final int[] LUMA={7,3,5,1,0,0,0,0,0,0};
    private static final int[] CHROMA={6,3,4,3,2,1,1,2,1,1};

    private final int w,h,edge;
    private final boolean damp,animeCamera;
    private final int[] src,objective;
    private final byte[] mask;
    private int eligible;
    private final int[] rowCounts;
    private final float[][] rows;
    private final float[] y=new float[6],a=new float[6],b=new float[6],cost=new float[6];
    private final float[] fraction=new float[6],debt=new float[6],error=new float[CHANNELS];
    private final float[] gates=new float[10];
    private final float[] local=new float[4];
    private final int[] cacheKeys=new int[4096];
    private final float[] cache=new float[4096*6];

    RegionalMixture(int[] original,int[] src,int w,int cutoff,Panel inks,boolean damp,int edge){
        this(original,src,w,cutoff,inks,damp,edge,false);
    }

    RegionalMixture(int[] original,int[] src,int w,int cutoff,Panel inks,boolean damp,int edge,boolean animeCamera){
        this.w=w;h=src.length/w;this.src=src;this.damp=damp;this.edge=edge;this.animeCamera=animeCamera;
        mask=new byte[src.length];rowCounts=new int[h+1];rows=new float[3][(w+4)*CHANNELS];
        for(int n=0;n<6;n++){
            int r=inks.component(n,0),g=inks.component(n,1),bl=inks.component(n,2);
            y[n]=luma(r,g,bl);a[n]=r-g;b[n]=bl-g;
        }
        for(int yy=0;yy<h;yy++){
            FrameTools.checkpoint(yy);
            for(int x=0;x<w;x++){
                int i=yy*w+x,c=original[i];
                int target=src[i],light=Quality.luma(c);
                if(light<cutoff)continue;
                boolean cool=muted(target);
                if(animeCamera?!celColour(target):!cool)continue;
                // Guard original edges and near-paper accents, even after cel pooling.
                if(animeCamera&&(light>=232||!smooth(original,w,h,x,yy)))continue;
                // A sparse 9x9 footprint checks both luminance and isoluminant
                // chromatic edges without a warm-skin or face-colour assumption.
                if(!smooth(src,w,h,x,yy))continue;
                if(solve(src[i])){
                    for(int n=0;n<6;n++)if(fraction[n]>0)mask[i]|=1<<n;
                    eligible++;rowCounts[yy+1]++;
                }
            }
        }
        objective=animeCamera?original.clone():src;
        for(int yy=1;yy<=h;yy++)rowCounts[yy]+=rowCounts[yy-1];
    }

    private static float luma(int r,int g,int b){return (54*r+183*g+19*b)/256f;}
    private static boolean muted(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
        int span=Cartoon.spread(r,g,b);
        return l<=191&&(span>=26||span>=14&&Math.abs(r-g)>=3)&&span<=68&&b>g+5&&r>=g-24;
    }

    private static boolean celColour(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
        int span=Cartoon.spread(r,g,b);
        if(l<96||l>229||span<13||span>104)return false;
        boolean skin=r-g>=10&&r-b>=12&&g-b>=-8&&g-b<=55;
        boolean lilac=r>g+8&&b>g+8;
        boolean blue=b>g+9&&b>=r-8&&g>=r-24;
        return skin||lilac||blue;
    }

    static boolean smooth(int[] src,int w,int h,int x,int yy){
        int c=src[yy*w+x];
        int i=yy*w+x;
        if(x>0&&RegionalDetail.gap(c,src[i-1])>12||x+1<w&&RegionalDetail.gap(c,src[i+1])>12
            ||yy>0&&RegionalDetail.gap(c,src[i-w])>12||yy+1<h&&RegionalDetail.gap(c,src[i+w])>12)return false;
        for(int dy=-4;dy<=4;dy+=2)for(int dx=-4;dx<=4;dx+=2){
            if(dx!=0&&dy!=0&&Math.abs(dx)!=Math.abs(dy))continue;
            int xx=Math.max(0,Math.min(w-1,x+dx)),v=Math.max(0,Math.min(h-1,yy+dy));
            if(RegionalDetail.gap(c,src[v*w+xx])>18)return false;
        }
        return true;
    }

    // In the existing ink RGB coordinate system, enumerate the two chromatic
    // inks whose mixture with paper and black reproduces the target. Because
    // mean RGB is fixed, minimizing luma and opponent variance is linear in
    // the fractions. Compare feasible four-ink mixtures; no LUT changes.
    int rankPick(int c,float rank){
        if(!solve(c))return -1;
        int last=0;
        for(int n=0;n<6;n++)if(fraction[n]>0){
            last=n;rank-=fraction[n];if(rank<0)return n;
        }
        return last;
    }
    private boolean solve(int c){
        int slot=((c^(c>>>12))*0x9e3779b9)>>>20,offset=slot*6;
        if(cacheKeys[slot]==c){
            if(cache[offset]<0)return false;
            System.arraycopy(cache,offset,fraction,0,6);
            return true;
        }
        cacheKeys[slot]=c;
        int r=c>>16&255,g=c>>8&255,bl=c&255;
        float light=Math.max(0,Math.min(255,luma(r,g,bl))),u=r-g,v=bl-g;
        for(int n=0;n<6;n++){
            float dl=y[n]-light,du=a[n]-u,dv=b[n]-v;
            cost[n]=dl*dl+.35f*(du*du+dv*dv);
        }
        float best=Float.POSITIVE_INFINITY,bestScale=0;
        int first=-1,second=-1;float one=0,two=0,white=0,black=0;
        for(int j=2;j<6;j++)for(int k=j+1;k<6;k++){
            float det=a[j]*b[k]-a[k]*b[j];
            if(Math.abs(det)<1)continue;
            float p=(u*b[k]-v*a[k])/det,q=(v*a[j]-u*b[j])/det;
            if(p<-.00001f||q<-.00001f)continue;
            float scale=1;
            if(animeCamera){
                p=Math.max(0,p);q=Math.max(0,q);
                float used=p*y[j]+q*y[k],dark=p*(255-y[j])+q*(255-y[k]);
                // Closest feasible chroma along the same hue ray at fixed luma.
                // This is only a proposal: compare the result against the unmodified LUT target.
                scale=Math.min(1,Math.min(light/Math.max(.00001f,used),(255-light)/Math.max(.00001f,dark)));
                if(scale<.30f||scale<bestScale-.00001f)continue;
                p*=scale;q*=scale;
            }
            float f=(light-p*y[j]-q*y[k])/255f,t=1-p-q-f;
            if(f<-.00001f||t<-.00001f)continue;
            float score=p*cost[j]+q*cost[k]+f*cost[1]+t*cost[0];
            if(scale>bestScale+.00001f||score<best){
                best=score;bestScale=scale;first=j;second=k;one=p;two=q;white=f;black=t;
            }
        }
        if(first<0){cache[offset]=-1;return false;}
        java.util.Arrays.fill(fraction,0);
        fraction[0]=Math.max(0,black);fraction[1]=Math.max(0,white);
        fraction[first]=Math.max(0,one);fraction[second]=Math.max(0,two);
        System.arraycopy(fraction,0,cache,offset,6);
        return true;
    }

    // The original renderer is the fallback at every location. Generate a
    // second candidate only for eligible pixels and accept it in local areas
    // where calibrated multiscale error actually improves. Never rewrite a
    // shadow, a contour or a noneligible pixel.
    void apply(int[] pixels,byte[] raw,int strength,boolean smart,boolean anime){
        if(eligible==0)return;
        byte[] candidate=new byte[src.length];
        // Only eligible locations are read in the second pass.
        for(int yy=0;yy<h;yy++){
            FrameTools.checkpoint(yy);
            int dir=(yy&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=yy*w+x;
                if(mask[i]==0)continue;
                int c=src[i],l=Quality.luma(c);
                int low=l,high=l;
                if(x>0){int v=Quality.luma(src[i-1]);low=Math.min(low,v);high=Math.max(high,v);}
                if(x+1<w){int v=Quality.luma(src[i+1]);low=Math.min(low,v);high=Math.max(high,v);}
                if(yy>0){int v=Quality.luma(src[i-w]);low=Math.min(low,v);high=Math.max(high,v);}
                if(yy+1<h){int v=Quality.luma(src[i+w]);low=Math.min(low,v);high=Math.max(high,v);}
                int power=smart?Reflective.strength(strength,l,high-low,false,false,anime):strength;
                candidate[i]=(byte)pixel(i,x,yy,dir,c,power);
            }
            advance();
        }
        // Evaluate overlapping windows in a fixed, globally aligned grid.
        // Update the sums after each accepted change, so each dot must improve
        // the current image rather than a stale copy of its neighbourhood.
        Window small=new Window(4,1),large=new Window(8,4);
        for(int yy=0;yy<h;yy++){
            FrameTools.checkpoint(yy);
            small.prepare(yy,raw);large.prepare(yy,raw);
            int dir=(yy&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=yy*w+x;if(mask[i]==0)continue;int preferred=candidate[i];
                if(preferred<0)continue;
                int old=Vision.ink(raw,i),win=old;
                java.util.Arrays.fill(local,0);
                small.collect(x,yy);large.collect(x,yy);
                float best=0;
                for(int n=0;n<6;n++){
                    if(n==old||(mask[i]&(1<<n))==0)continue;
                    if(animeCamera&&isHarsh(src[i],n))continue;
                    if((strength<100||smart)&&n!=preferred)continue;
                    float dl=y[n]-y[old],du=a[n]-a[old],dv=b[n]-b[old];
                    float gainL=2*local[0]*dl-local[3]*dl*dl;
                    float gainC=2*local[1]*du+2*local[2]*dv-local[3]*(du*du+dv*dv);
                    // No improvement in one axis may pay for a regression in
                    // the other. Prefer the spatially diffused proposal when comparable.
                    float score=gainL+.35f*gainC;
                    if(n==preferred)score*=1.25f;
                    if(gainL>=0&&gainC>=0&&score>best+.05f){
                        best=score;win=n;
                    }
                }
                if(win!=old){
                    float dl=y[win]-y[old],du=a[win]-a[old],dv=b[win]-b[old];
                    small.change(x,yy,dl,du,dv);large.change(x,yy,dl,du,dv);
                    write(pixels,raw,i,win);
                }
                // A nearby swap preserves pigment counts exactly. It can
                // smooth a patch when neither individual change is desirable.
                int xx=x+dir,j=i+dir;
                if(strength<100||smart||xx<0||xx>=w||candidate[j]<0
                    ||RegionalDetail.gap(src[i],src[j])>4)continue;
                int other=Vision.ink(raw,j);
                if(win==other||(mask[i]&(1<<other))==0||(mask[j]&(1<<win))==0)continue;
                if(animeCamera&&(isHarsh(src[i],other)||isHarsh(src[j],win)))continue;
                float dl=y[other]-y[win],du=a[other]-a[win],dv=b[other]-b[win];
                java.util.Arrays.fill(local,0);
                small.swap(x,xx,yy);large.swap(x,xx,yy);
                float gainL=2*local[0]*dl-local[3]*dl*dl;
                float gainC=2*local[1]*du+2*local[2]*dv-local[3]*(du*du+dv*dv);
                if(gainL>=0&&gainC>=0&&gainL+.35f*gainC>.05f){
                    small.change(x,yy,dl,du,dv);large.change(x,yy,dl,du,dv);
                    small.change(xx,yy,-dl,-du,-dv);large.change(xx,yy,-dl,-du,-dv);
                    write(pixels,raw,i,other);write(pixels,raw,j,win);
                }
            }
        }
    }

    private static final class ScreenRanks {
        static final byte[] ROW=new byte[4096];
        static {
            for(int y=0;y<64;y++)for(int x=0;x<64;x++){
                float v=Regional.GrayNoise.at(x,y);
                int rank=0;
                for(int j=0;j<64;j++)if(Regional.GrayNoise.at(j,y)<v)rank++;
                ROW[y*64+x]=(byte)rank;
            }
        }
        static float rank(int x,int y){return (ROW[(y&63)*64+(x&63)]+.5f)/64;}
    }

    // Screen gentle interiors with a position-only rank instead of carrying
    // a directional error from the previous dot. Keep a single phase across
    // the frame. A shallow shear breaks the exact 64-pixel repetition.
    // Test the source hue before the LUT can shift dark teal towards green.
    // A strong green lead is always eligible. At the margins, crossfade the
    // probability of a screened dot instead of cutting a seam into the ramp.
    static int greenScreenAllowance(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
        int hue=Math.max(0,Math.min(12,g-Math.max(r,b)-5));
        int light=Math.max(0,Math.min(40,l-106));
        return 255-(255*(12-hue)*(40-light)+240)/480;
    }

    void screen(int[] pixels,byte[] raw,int strength,int cutoff){
        screen(pixels,raw,strength,cutoff,null);
    }

    void screen(int[] pixels,byte[] raw,int strength,int cutoff,byte[] sourceAllowance){
        screen(pixels,raw,strength,cutoff,sourceAllowance,null);
    }

    void screen(int[] pixels,byte[] raw,int strength,int cutoff,byte[] sourceAllowance,boolean[] protect){
        int[] order={0,1,2,3,4,5};
        for(int j=1;j<6;j++)for(int k=j;k>0&&y[order[k]]<y[order[k-1]];k--){
            int swap=order[k];order[k]=order[k-1];order[k-1]=swap;
        }
        boolean haveNonGreen=false;
        for(int yy=4;yy<h-4;yy++){
            FrameTools.checkpoint(yy);
            for(int x=4;x<w-4;x++){
                int i=yy*w+x,c=objective[i],l=Quality.luma(c);
                if(l<46||l>=227)continue;
                int r=c>>16&255,g=c>>8&255,b=c&255;
                boolean green=g>Math.max(r,b)+6;
                if(!green){
                    haveNonGreen|=l>=cutoff+8&&l<=224;
                    continue;
                }
                int allowance=sourceAllowance==null?255:sourceAllowance[i]&255;
                if(allowance==0)continue;
                // Sample across several scales so a contour cannot be
                // reclassified as a fill just because its luma is constant.
                int jump=Math.max(Math.max(RegionalDetail.gap(c,objective[i-4]),RegionalDetail.gap(c,objective[i+4])),
                    Math.max(RegionalDetail.gap(c,objective[i-4*w]),RegionalDetail.gap(c,objective[i+4*w])));
                if(jump>14||!smooth(objective,w,h,x,yy))continue;
                float fade=Math.max(0,Math.min(1,(15-jump)/6f));
                fade*=Math.min(1,(l-45)/12f)*Math.min(1,(227-l)/12f);
                fade*=allowance/255f;
                if(strength<100)fade*=(strength-65)/35f;
                if(fade<1&&Regional.GrayNoise.at(3*yy+13,x-yy+29)>=fade)continue;
                if(!solve(c))continue;
                float rank=ScreenRanks.rank(x+(yy>>5),yy);
                int win=order[5];
                for(int n:order)if((rank-=fraction[n])<0){win=n;break;}
                // Keep the diffuser's non-white choice if the screen would
                // put a new white dot into a protected shadow.
                if(win!=1||protect==null||!protect[i])write(pixels,raw,i,win);
            }
        }
        if(strength>=90&&haveNonGreen)breakRuns(pixels,raw,cutoff,protect);
    }

    // Swap only adjacent dots in genuinely flat non-green regions. Keep
    // the exact pigment counts and reject swaps that worsen the current
    // small- or large-scale colour structure.
    private void breakRuns(int[] pixels,byte[] raw,int cutoff,boolean[] protect){
        Window small=new Window(4,1,true),large=new Window(8,4,true);
        for(int yy=0;yy<h;yy++){
            FrameTools.checkpoint(yy);
            small.prepare(yy,raw);large.prepare(yy,raw);
            if(yy<5||yy+5>=h)continue;
            int dir=(yy&1)==0?1:-1;
            for(int x=dir==1?5:w-6;x>=5&&x<w-5;x+=dir){
                int xx=x+dir,i=yy*w+x,j=yy*w+xx,c=objective[i],l=Quality.luma(c);
                if(l<cutoff+8||l>224||(c>>8&255)>Math.max(c>>16&255,c&255)+6
                    ||RegionalDetail.gap(c,objective[j])>2)continue;
                int old=Vision.ink(raw,i),other=Vision.ink(raw,j);
                if(protect!=null&&(other==1&&protect[i]||old==1&&protect[j]))continue;
                if(old==other||isHarsh(c,other)||isHarsh(objective[j],old))continue;
                float dl=y[other]-y[old],du=a[other]-a[old],dv=b[other]-b[old];
                if(!smooth(objective,w,h,x,yy)||!smooth(objective,w,h,xx,yy)
                    ||RegionalDetail.gap(c,objective[i-4*w])>3||RegionalDetail.gap(c,objective[i+4*w])>3
                    ||RegionalDetail.gap(c,objective[i-4])>3||RegionalDetail.gap(c,objective[i+4])>3)continue;
                java.util.Arrays.fill(local,0);
                small.swap(x,xx,yy);large.swap(x,xx,yy);
                float gainL=2*local[0]*dl-local[3]*dl*dl;
                float gainC=2*local[1]*du+2*local[2]*dv-local[3]*(du*du+dv*dv);
                if(gainL<0||gainC<0)continue;
                int before=lineRuns(raw,i,j,old)+lineRuns(raw,j,i,other);
                if(before==0||lineRuns(raw,i,j,other)+lineRuns(raw,j,i,old)>=before)continue;
                small.change(x,yy,dl,du,dv);large.change(x,yy,dl,du,dv);
                small.change(xx,yy,-dl,-du,-dv);large.change(xx,yy,-dl,-du,-dv);
                write(pixels,raw,i,other);write(pixels,raw,j,old);
            }
        }
    }

    // Count 5-dot collinear runs containing this pixel. The other member
    // of the proposed swap is always a different ink, before and after.
    private int lineRuns(byte[] raw,int i,int stop,int ink){
        int count=0;
        for(int axis=0;axis<4;axis++){
            int d=axis==0?1:axis==1?w:axis==2?w-1:w+1;
            int left=0,right=0;
            while(left<4&&i-(left+1)*d!=stop&&Vision.ink(raw,i-(left+1)*d)==ink)left++;
            while(right<4&&i+(right+1)*d!=stop&&Vision.ink(raw,i+(right+1)*d)==ink)right++;
            count+=Math.max(0,left+right-3);
        }
        return count;
    }

    private static boolean isHarsh(int target,int ink){
        if(ink!=0&&ink!=1)return false;
        int light=Quality.luma(target);
        return ink==0?light>=176:light<=100;
    }

    private static void write(int[] pixels,byte[] raw,int i,int ink){
        pixels[i]=Photo.palette[ink];
        int shift=(1-(i&1))*4;
        raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[ink]<<shift));
    }

    // A rolling bank of windows needs only O(width) scratch. At each
    // scanline, initialize windows starting there; previous windows already
    // include the accepted edits in preceding rows.
    private final class Window {
        final int size,stride,cols,lines,depth;
        final float[] sums,vertical;
        final float scale;
        final boolean allRows;
        Window(int size,int stride){this(size,stride,false);}
        Window(int size,int stride,boolean allRows){
            this.size=size;this.stride=stride;this.allRows=allRows;
            cols=(w-size)/stride+1;lines=(h-size)/stride+1;
            depth=(size+stride-1)/stride;
            sums=new float[cols*depth*3];vertical=new float[w*3];
            scale=1f/(size*size*size*size);
        }
        void prepare(int yy,byte[] raw){
            if(yy%stride!=0||yy+size>h||!allRows&&rowCounts[yy+size]==rowCounts[yy])return;
            java.util.Arrays.fill(vertical,0);
            for(int j=yy;j<yy+size;j++)for(int k=0;k<w;k++){
                int i=j*w+k,c=objective[i],n=Vision.ink(raw,i),q=k*3;
                int r=c>>16&255,g=c>>8&255,bl=c&255;
                vertical[q]+=luma(r,g,bl)-y[n];
                vertical[q+1]+=r-g-a[n];vertical[q+2]+=bl-g-b[n];
            }
            int start=(yy/stride%depth)*cols*3;
            float l=0,u=0,v=0;
            for(int k=0;k<w;k++){
                int q=k*3;
                l+=vertical[q];u+=vertical[q+1];v+=vertical[q+2];
                if(k>=size){
                    int old=q-size*3;
                    l-=vertical[old];u-=vertical[old+1];v-=vertical[old+2];
                }
                int x=k-size+1;
                if(x>=0&&x%stride==0){
                    int at=start+x/stride*3;
                    sums[at]=l;sums[at+1]=u;sums[at+2]=v;
                }
            }
        }

        void collect(int x,int yy){
            float l=0,a=0,b=0,count=0;
            for(int v=Math.max(0,(yy-size+stride)/stride);v<lines&&v<=yy/stride;v++)
                for(int u=Math.max(0,(x-size+stride)/stride);u<cols&&u<=x/stride;u++){
                    int q=((v%depth)*cols+u)*3;
                    l+=sums[q];a+=sums[q+1];b+=sums[q+2];count++;
                }
            local[0]+=l*scale;local[1]+=a*scale;local[2]+=b*scale;local[3]+=count*scale;
        }

        // Only windows containing exactly one of the two positions
        // change. Use opposite signs on opposite sides of the pair.
        void swap(int x,int xx,int yy){
            int left=Math.min(x,xx),right=Math.max(x,xx),sign=x==left?1:-1;
            for(int v=Math.max(0,(yy-size+stride)/stride);v<lines&&v<=yy/stride;v++){
                int line=(v%depth)*cols*3;
                int start=left-size+1;
                if(start>=0&&start%stride==0&&start/stride<cols)exclusive(line+start/stride*3,sign);
                if(right%stride==0&&right/stride<cols)exclusive(line+right/stride*3,-sign);
            }
        }
        void exclusive(int q,int sign){
            local[0]+=sign*sums[q]*scale;local[1]+=sign*sums[q+1]*scale;
            local[2]+=sign*sums[q+2]*scale;local[3]+=scale;
        }

        void change(int x,int yy,float dl,float du,float dv){
            for(int v=Math.max(0,(yy-size+stride)/stride);v<lines&&v<=yy/stride;v++)
                for(int u=Math.max(0,(x-size+stride)/stride);u<cols&&u<=x/stride;u++){
                    int q=((v%depth)*cols+u)*3;
                    sums[q]-=dl;sums[q+1]-=du;sums[q+2]-=dv;
                }
        }
    }

    private void advance(){
        float[] tmp=rows[0];rows[0]=rows[1];rows[1]=rows[2];rows[2]=tmp;
        java.util.Arrays.fill(tmp,0);
    }

    private int pixel(int i,int x,int yy,int dir,int target,int power){
        if(!solve(target))return -1;
        int q=(x+2)*CHANNELS;
        float strength=Math.min(1,power/100f);
        float sum=0,weighted=0;
        for(int n=2;n<6;n++){
            debt[n]=fraction[n]+rows[0][q+n-1];
            sum+=rows[0][q+n-1];
            weighted+=rows[0][q+n-1]*y[n];
        }
        float light=luma(target>>16&255,target>>8&255,target&255)+rows[0][q];
        // Reconstruct neutral coverages from independent luma and chroma
        // debt; choose the most underrepresented ink with a small screen bias.
        float whiteDebt=(rows[0][q]-weighted)/255f;
        debt[1]=fraction[1]+whiteDebt;debt[0]=fraction[0]-whiteDebt-sum;
        int win=0;float best=-Float.MAX_VALUE;
        for(int n=0;n<6;n++){
            if(fraction[n]<=0)continue;
            float noise=(Regional.GrayNoise.at(x+19*n,yy+31*n)-.5f)*.22f*strength;
            float score=debt[n]+noise;
            if(score>best){best=score;win=n;}
        }
        error[0]=light-y[win];
        for(int n=2;n<6;n++)error[n-1]=debt[n]-(win==n?1:0);
        float totalL=0,totalC=0;
        for(int j=0;j<gates.length;j++){
            int xx=x+dir*DX[j],v=yy+DY[j];
            float gate=0;
            if(xx>=0&&xx<w&&v<h&&mask[v*w+xx]!=0){
                int jump=RegionalDetail.gap(src[i],src[v*w+xx]);
                gate=damp?Math.max(0,1-jump/(34f-.14f*edge)):1;
            }
            gates[j]=gate;totalL+=gate*LUMA[j];totalC+=gate*CHROMA[j];
        }
        for(int j=0;j<gates.length;j++){
            if(gates[j]==0)continue;
            float[] dest=rows[DY[j]];int at=q+dir*DX[j]*CHANNELS;
            // Normalize only across compatible destinations. Cap gain near
            // boundaries rather than dumping a whole region's debt onto a dot.
            float wl=strength*gates[j]*LUMA[j]/Math.max(4,totalL);
            float wc=strength*gates[j]*CHROMA[j]/Math.max(7,totalC);
            dest[at]+=wl*error[0];
            for(int n=1;n<CHANNELS;n++)dest[at+n]+=wc*error[n];
        }
        return win;
    }
}
