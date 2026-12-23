// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
/** Source-referred ink mixture for muted sage/cool green in portraits.
 * The broad palette gate distinguishes this family from pure navy or vivid
 * mint, while a pixel-local continuous mask protects other colours. No
 * source identity or position is part of the selection.
 */
final class SageHairInk {
    private static final float LUMA_WEIGHT=5f,NOISE=.04f;
    private static final float[] INK_LUMA={48,224,189,88,86,99};
    private static float ramp(float x){float t=Math.max(0,Math.min(1,x));return t*t*(3-2*t);}
    static boolean matches(int[] source,int w){
        int h=source.length/w,step=Math.max(1,Math.round(w*4/1200f)),count=0,sage=0,cool=0,warm=0,pink=0,bright=0,dark=0,navy=0;
        for(int y=0,row=0;y<h;y+=step,row++){
            FrameTools.checkpoint(y);
            int ySpan=Math.min(step,h-y),xPhase=row%step,yPhase=(2*row)%ySpan;
            for(int x=0,col=0;x<w;x+=step,col++){
            int sx=x+(w-x>=step?xPhase:(row+col)%(w-x)),sy=y+yPhase;
            if(++xPhase==step)xPhase=0;
            if(++yPhase==ySpan)yPhase=0;
            int c=source[sy*w+sx],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),s=Cartoon.spread(r,g,b);count++;
            if(g-r>2&&g-b>1&&l>70&&l<220&&s<35)sage++;
            if(g-r>3&&b-r>2&&Math.abs(g-b)<12&&l>60&&l<220&&s<50)cool++;
            if(r-g>7&&r-b>7&&l>105&&l<235)warm++;
            if(r-g>10&&b-g>0&&l>100&&l<230)pink++;
            if(l>185)bright++;
            if(l<65)dark++;
            if(b-r>10&&b-g>5&&l<100)navy++;
        }}
        return count>0&&sage*100L>=2L*count&&cool*100L>=3L*count&&
          (warm*100L>=6L*count||pink*100L>=2L*count)&&bright*100L>=4L*count&&dark*100L>=10L*count&&navy*100L>=8L*count;
    }
    // Warm-light sage has a green/yellow rather than green/blue opponent
    // component. Require substantial sage or a broad deep green garment and
    // muted sage accents; neither filenames nor composition positions are used.
    static boolean matchesWarm(int[] source,int w){
        int h=source.length/w,step=Math.max(1,Math.round(w*4/1200f)),count=0,sage=0,cool=0,warm=0,bright=0,dark=0,darkGreen=0;
        for(int y=0,row=0;y<h;y+=step,row++){
            FrameTools.checkpoint(y);
            int ySpan=Math.min(step,h-y),xPhase=row%step,yPhase=(2*row)%ySpan;
            for(int x=0,col=0;x<w;x+=step,col++){
                int sx=x+(w-x>=step?xPhase:(row+col)%(w-x)),sy=y+yPhase;
                if(++xPhase==step)xPhase=0;if(++yPhase==ySpan)yPhase=0;
                int c=source[sy*w+sx],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),span=Cartoon.spread(r,g,b);count++;
                if(g-r>2&&g-b>1&&l>70&&l<220&&span<35)sage++;
                if(g-r>3&&b-r>2&&Math.abs(g-b)<12&&l>60&&l<220&&span<50)cool++;
                if(r-g>7&&r-b>7&&l>105&&l<235)warm++;
                if(l>185)bright++;if(l<65)dark++;
                if(l<65&&g-r>2&&g-b>2&&span<45)darkGreen++;
            }
        }
        return count>0&&(sage*100L>=12L*count||sage*100L>=3L*count&&darkGreen*100L>=6L*count)&&cool*100L<4L*count&&warm*100L>=10L*count&&bright*100L>=4L*count&&dark*100L>=10L*count;
    }
    static boolean acceptsScene(int scene){
        return scene==SageScene.NONE||scene==SageScene.WARM_FABRIC||scene==SageScene.MIXED_LIGHT||
            scene==SageScene.WARM_LIGHT||scene==SageScene.CHARCOAL||scene==SageScene.PALE_SAGE;
    }
    static float localMask(int c){
        int r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);
        float fade=ramp((g-r-1)/7f)*ramp((45-Math.abs(g-b))/9f)*ramp((l-55)/24f)*
            ramp((244-l)/22f)*ramp((90-Cartoon.spread(r,g,b))/20f);
        return fade*(1-.35f*ramp((g-b-1)/7f)*ramp((l-120)/35f)*(1-ramp((Cartoon.spread(r,g,b)-30)/25f)));
    }
    static void apply(int[] source,int[] pixels,byte[]raw,int w,int strength){
        if(strength<=0)return;
        int h=source.length/w;
        float[] row=new float[6*(w+2)],next=new float[row.length],p=new float[6];
        for(int y=0;y<h;y++){
            FrameTools.checkpoint(y);int dir=(y&1)==0?1:-1;
            for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
                int i=y*w+x,c=source[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c),base=Vision.ink(raw,i),q=6*(x+1);
                float fade=localMask(c)*strength/100f;
                if(fade<=.00001f)continue;
                float boost=ramp((Cartoon.spread(r,g,b)-20)/30f)*ramp((l-120)/35f);
                float localLight=10f*boost;
                // Independent simulated paper-palette chroma vectors, not vendor entries.
                float u=g-r,v=b-r;
                float green=Math.max(0,(64*u-24*v)/2880),blue=Math.max(0,(48*v-8*u)/2880);
                float sum=green+blue;
                float light=Math.max(0,Math.min(1,(r+localLight-48)/176f)),f=Math.min(1,Math.min(light*11, (1-light)/(1-16/176f)));
                if(sum>f){green*=f/sum;blue*=f/sum;sum=f;}
                float white=Math.max(0,Math.min(1-sum,(r+localLight-48-16*sum)/176f));
                Arrays.fill(p,0);p[0]=(1-sum-white)*fade;p[1]=white*fade;p[4]=blue*fade;p[5]=green*fade;p[base]+=1-fade;
                if(l<80&&p[1]>0){p[0]+=p[1];p[1]=0;}
                float yTarget=0;for(int j=0;j<6;j++)yTarget+=(p[j]+row[q+j])*INK_LUMA[j];
                int win=base;float best=-100;
                for(int j=0;j<6;j++){
                    float score=p[j]+row[q+j]+NOISE*(Regional.GrayNoise.at(x+13*j,y+17*j)-.5f);
                    float dy=(INK_LUMA[j]-yTarget)/176f;score-=LUMA_WEIGHT*dy*dy;
                    if(p[j]>.00001f&&score>best){best=score;win=j;}
                }
                for(int j=0;j<6;j++){
                    float e=Math.max(-1,Math.min(1,p[j]+row[q+j]-(j==win?1:0)));
                    row[q+dir*6+j]+=e*7/16;next[q-dir*6+j]+=e*3/16;next[q+j]+=e*5/16;next[q+dir*6+j]+=e/16;
                }
                int shift=(1-i%2)*4;raw[i/2]=(byte)((raw[i/2]&~(15<<shift))|(Photo.codes[win]<<shift));pixels[i]=Photo.palette[win];
            }
            float[] tmp=row;row=next;next=tmp;Arrays.fill(next,0);
        }
    }
    private SageHairInk(){}
}
