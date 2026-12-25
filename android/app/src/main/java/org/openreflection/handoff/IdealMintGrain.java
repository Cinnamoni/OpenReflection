// SPDX-License-Identifier: GPL-3.0-only
package org.openreflection.handoff;
import java.util.Arrays;
import java.util.Base64;

/** Luminous mint and green-cyan scenes exceed the six-pigment gamut.
 * Recover source lightness with a cyan mixture and decorrelate error diffusion
 * in flat regions. No camera-calibration or image-identity dependency. */
final class IdealMintGrain {
 private IdealMintGrain(){}
 // Procedurally generated toroidal 64x64 void-and-cluster rank field, seed 73417.
 // Only used for threshold selection; every quantization residual is preserved.
 private static final byte[] RANK=Base64.getDecoder().decode(
  "fSHkznmz5YzQcymw7RQx9gJK5l+y9qYhtjuN00eI426TPHPbZ5bHCNtRtT2WFM/yAoHGEK5D9JS1MmDGK5c+t+5dQQL4VzwOW/wJi8xRdryabzQg"+
  "g0AT2IAF5y6/IFXF/RKgK7MZO+qFoRx56EqJozxd95fgYifRa/oJ11bzahqUyYWqMWzDgKVGvWggp95FHPHUnsHfclHLn3Rc+ZkDqUeA60/Te6lL"+
  "vzL40WW6KHDXuh42ewWOTBSEoEGIEqvRCVG6H5fVGeov3Jo4830OkF2udwZlLZH9KkjEEa5o4DPMHLthAvdrHpJeEEaqF/pTC3mlT8mz6qXFLuxv"+
  "v+JHef044nDwRZCwbRSE1GEsyes8xCZQ6agMtGcX8IM/J4x1XOSPOobBM9jwdMmagTrIjOky2mb9F3A93GO0GzieYyi0oRNWvwxgJvhWxAJItphu"+
  "CYf5l845W9qFpNRSuurPnwiwKaXdFJxVCawm5wLcXp0br0SULIlYJH8CTpD5C9qMataAJ6eG4cp6QKLkif0aTuSmL2kRe/BDvzoilgtZHUH3TXPw"+
  "Y0m4jNBBh1JqtyNJwoLxB7vgrvXAn+HKelfEQgdbmcz6MFCZCrsccS+rXtEkdNxJvasjmQJ84XH9pmu5ftcPwyF7/DVm7Lsv/aZ69GwSWc5qSwyV"+
  "RR1zMyKnGeov9DdMBW6wOdmP8VrbDIGbtT/HHYrlU275xmAwyYgs6BeWXTSfzgV1Hp8O1ZFDCNEy3Y8joTJ21mTttV7yjbp3nYe53nzG6RhnSSSw"+
  "Q8U09gNok/xiCdU0pUgYskQE1FM6y62G7EKT48VKfWAayWSUqEG25oH7xhWLOw6Y0jpT28kWZyqVIVme/HfRm4Rm3lF/5xSoOHq0jhHlgJrxc6qS"+
  "bfwIS7kXX6wo+LQ57oIr6RZ7UgE9rFgr4KXESoEFcChH7VSr90K9hwHCGz3nE5Iju1wwwEvNH/VpuFTOJFjkH7svftcqct1QimgD252wTbxg+cFz"+
  "0BKOvG9T9y3gt/uplHoD02wP4TWnVe5yujCs0kWj3XDwnF1GKtgHOJG/DUbrn1Jn8prAED/LklIjeArZiDcdmO1oRfIZfglokR9fEMU6totLpXpg"+
  "2i6VCk7+bgfxghEniQHdg6eTdvxq2YVkjBLGrQGFJemm8hlwwfw+nBGu4FklqdWaM7PYostBfupo2yX0GMjtIbxqsobNnVl9NJjLYrVCvhrtx0ce"+
  "skosrNwm+DdK0Fp+bDaz3jBozlbvb0fJgzYFVeSHPiJQ47EwoU91nmM7lglR+iTmFzzbHcNM6zmT/W03fA9m4p4B88xCe1+P36QzvQhOhJkFrI4z"+
  "xSiUDrP1eMscXfy/dgKOHP7DE+YruHDYhKJIdmG8i/aiaAbZFlah11OuMryAXJVxDafBGXYN/o/l0yL1R+hgFnun+2HYSZFouKMMlFjvzl0JOK+H"+
  "1FX2QSrPA8MwqghUKrmEqnfILQj1is4j6hk+w1PiKe+0akQgqWa7Vn4d1bXhAkB1LqIROPIrcd8vpj+C3JNqRwKcGo2uX/GX2nrpcdM88iFI7oC1"+
  "ZD+ZTW7Vof4vg5lAVdrGfFMRnyzFlT5tTo/NuB3nwNlOis1GuRtttkvHHfC1dcnqEXM1hhRLJJ4Oj2HBbBiY0yHgBPaoNIcIs1/QA6kVli320HLh"+
  "Y/4On+0lW/GJVWuYAbBgEPqL4yn3X37XNiVbRLzhT7H2ZMm0/lHeLqLjO1d0rINYEr9PaesgePmKYuuzSo85Aa4mhb83sXwKpDoWee8n23icUAul"+
  "NxWqTZP7p4cjfQvRK5M3gUAWr4IExosU/jHG2ZLmKNOXR7oy3kIceAvA7YJF3VLRZxjcRcn+s89Uoz2/Mcxid5nA5wdizg3lm8deonPlBNpql9Jb"+
  "+ElmvKBPfBs7c66AFMhbDXLJodleKqNZu5d0BfmOqm8oXI0xGYfmaxf0sdpGhSlzun9TLW07/R5MrVq/Ju91Nh6t5grXJGO481oB+jvjpY21VDOL"+
  "+3HTFjPyIUO1K0vomgTbZve3BphJhCgBbdDzozkY9K7SAbSO1Bj4hUS4Csycdy2TP4TlC6RFxZNnfRr3I+sDsEQOkOJoyKaB5l3LF4PCPqFzQ1rI"+
  "7KRe5C9PEF3fw5ZDhFfrPn01mg+oZ02K8VPQbPSqyJF33h+sLVLSP2qX3H7KVKo+fAlU1poMd/KtT+MQwCHgfSU+vo60nseLRyNmEeGhIWTB4XLN"+
  "7B/ivToBuh1JE1c4JmKFy+4Groe/Kl47H+rBG/61Lms9vTJhH34rkO+CqAxu1BX5CWQn/ap27rczb8qXDFAoXTJ8nhhjhuCgf9Vy6Ln9EzxuluJX"+
  "EdCn+XKYYodKjuMX+Incncf7bLJKLcVS9a1Wds7pgzYKypBT0wf6QbHxoozBRtp197ElXPotsAOZVdSkTsEbcupIgAm5Mg/TJMaiek6sBkJVEtVc"+
  "AdiYO4wrnEAhSrxs3FscOaeKJ3KEHdYC/q8MWzOUQ8MPjUzPe0CKCvMtjzq0mSzVTeSn8XFcA9EmZvB1tpY7pPJ3Y+MTy+6G4JUWokC283roScPl"+
  "U71oTHY4isTVFOZwnutpMfAYrd5hfMv+AWLvjF13O5FGtDnokMQb0zLsehu8NR+wfFsDrmVUz/eIBZxnE69iDKAvkeQUpe8iTICqUjjJC6Vbw202"+
  "uyKjQnjFE7IkyQfAF/abdDBXn4QKY86NWdKf+EPAbzS5DHgnTt4uyDbXkjzL+Bqxz1ZtmbrzCtIlgrbfkSr3mFAP3FbUNKNE25rrZ4bWTA27/EPl"+
  "sE0n/ghHahDbKI3+nts7vm+sWIr8dCLrekZlgTom3QQ5eGCU/mM+HnhKBMyF7GqVF4T5aX0bWC2rIGHhpiN1FpTCb6W44YOVVKbQGUiA8ZAc6RC6"+
  "TgSqWLUHyJzsvIivWeIsvhqi7VbQ6KtjMaa+LOa5VwXoPrT9eMyWNoXZXtA17z0ady/FN/EHe14lrwRZyplpKd2YzSyO4SVcDUVo+xPMhUXccQa9"+
  "lxV+IvxEBnxLmzHAoMqNOAFR82oJSKmLBmDUkk/2FaxnvjDuxZbWMHY/8ah/QWX5SHSo93nYIJZAobcOUbGLLWxIt9SPXM/wZhHehkwOcNqjwhey"+
  "5MQb97p7rOoCoFzaQpLfcRhlS/q7CtFUHugPvhfWVS6Qq1PndCfrapv0RODH9TZyD7KXI8OrcCL0XuYeZUJ7jy6ZU2siQytYhtF0I4ETqUCL6xCk"+
  "iV8ulMJtq4GcOLcDzT3AGM9afzXSJnocVwGg5E/aNYJG/jvRliisi83uJFv+PX7oz57iwiGxSOW5+FLTOLh7KeKyef8BPdcqYvGJaekSa46pAPi7"+
  "DGHBl62EYieIGmvjAlmjFnm8QVUInrrYBcuvEUmDCmo6/xGMMmQAoBxrzlhCE9hNpoT1TMgV2UWifP0z4USgT4/mPf0Tzuy+pvPGnbmLyGTtMdT7"+
  "gjVOcqNgJ5O4XfCrlXHMVpzKeN//mAfzoXAiyGUfmgt5rVgevitRtmMgyIEbsmwpfUUvWAo9YkkeNOYJTZ8PbbMb6o0X5Xf2ONQvFd9BqAjzI7Na"+
  "RLszhr7nkzi141TA7TOT9IHdCIeZ2HDwNJzeWNa3dJXXgBX6eNVxrYjFWpHZZMdAtjFQxwBujsRRHoHcb0qRKoNl1k0PKVr0B4tsPKFzBbJCXMry"+
  "FD1WBrxLEImgBfYjruiSu6NXITn4HOUnTKYD9GzUqolGp/p7Zu+3NMMU7dmuHu2da918qUfLJdcV5GHSJqhyLsGr5ZB3+cwj609nxz9vK0wL7pG5"+
  "YnlEt/cwg1ebDCZb5hkrsweRJptefqQEy1V9LrZAxxZ1762QTrk3iPkWlk19ZinPOWGlbTO0GYpUAMzfgcRH3wTUnQ1zlsI64H3/vZbWX0nmzlb8"+
  "PtBpQfoPp9EAkPygLlQOaP99HZ/CaenXAP+dGLYLQsOE45zS/5msXDAWbKI3jMNd3SLtFalFZBQ5f8OiN24arwvpKZNxN1/yUnk2Y72I4jXFR9tW"+
  "C0YysolCWt1+6oz1DzpwLBV3OfCNsPsgU+sZNKhJaY7NKdyybQnuHorAe9yMqVDC3LKIGrroHd4GzqQglwKvc+aCoBLNJLtuR60lTWDZsFi62mQN"+
  "x0B4z6tnfv2L0g63dFCahvZElWHVBU0xYCKAFUYl45o8caqNTnVa74Jh9TC40lfvdaPzMQeU172ifAXqQ4Yhm+JpBo8n2T8AtFk09h/pAM4oWd2s"+
  "Lfmb57HM9J+/eGPKCEnWK/oYObXTP6ESkCA6ZRxJisfhV3gSPvuSMqHC+UwsuFH1vZtSym/ioYFAvV1ypcYNdlO3ghBAbwRb7A80/IK+X5iygN8O"+
  "bSLiVGz7vZXWsxBeniHuZ9AabstcCm+ridkbfzcQ8IcvTQjVqZAu5Bo/jugZPWrCktc2iNCUsFSfE/AfQcaSS6rKisBDpgSB7C909kGtNreOUbMh"+
  "7n8v6A9mo+VddLEinfl5XxX0SoO2/2W/ndLuKEv/pB9kROQm20Z/aecAX/YodAfpejLdThdiwocA1oMN8jDdm0XVVr48ykUl0ZXnZMAbsyzGaNgG"+
  "mk4eMnkAYa0WdVS2KnoAa4rJMNOdeDSg2FI6rRTIZ5zNPJXfT23ISKZ5YAOAtR2dev+RtwRMOQ3eRZTsQXyhKMx/3qf3UJfghcQI8NitwvimC69R"+
  "HLPuEn+8/41g7yp9+q8TLKD7KWPkJL/8N4/xYAcuVXDxqcqLdFrYhgq7OedXDmtBxCnPNFnnPZKASF4dPGX0jN9Hac1cGZopS7mjG0Zu51u2GYzB"+
  "CpNNpNARSNrGqOEYhFop/K8zGKhR+2Wwj/K4lBmJcg2dsWkaozXshZq/JHUNvpE2q0LgyXYA31nDCYLKRHXsqz/Xchdhfq5uH4hDwtsRa5gA68Vw"+
  "0ywRdiBQNdZa5LbzRiXI+27KDNlP6j/PXS3jBPOFaRX1hj+S7KgxkN4GNVh/9S3E4CrtPJj4ZjGcuT7NT39hO5uIweWfxgNxqRI3Y9ONUBAsjq8m"+
  "cwOpkPt9p27SIMFXNafUKHde9R9lvZvPFWi0jVCbDL5YALF6IPWJ5Su5H/cF20NbMf+H30L4f6ICdeCr6UzSXKDiVSC1GDtZk0qxmMwOZbgWSM+v"+
  "Tv+HJ+KkAD/6Z9WC6TbR419KC3Go1oqkUXG0FH5ksSSXUiC46jO+XwZ2PP+FNcJ3Sc3svCr6CG/nT/2f2okDnXsSPrpLX8x5GrJKHW+kTRKUrMcj"+
  "VUAP6cQ39aTSDT3NbMHaWpFIHpz0xBO4JNdl8waDmRB72D6NJ3wcPHDoNscq1mvulSLyntkuiKrNJIy87zWD/53hf2wllRyI51We7QaJOhb/bcuG"+
  "MaVmkkwSmy2uUN9DZJ7FXq/RksQNUo9m8laoDHO3OA5avu8HRPtZdiZp1QRivTBXsN1LayzAdh1Q46V5sQveUg==");
 /** Shared procedural blue-noise threshold; deterministic per coordinate. */
 static float blueNoiseThreshold(int x,int y){
  int tile=(x>>6)*0x9e3779b9+(y>>6)*0x85ebca6b;tile^=tile>>>16;
  int nx=(x+(tile&63))&63,ny=(y+((tile>>>8)&63))&63;
  return (RANK[ny*64+nx]&255)/127.5f-1;
 }
 static float ramp(float x){return IdealCyanMaterial.ramp(x);}
 static int route(int[] p,int w,int h){
  int s=Math.max(1,Math.round(w*4/1200f)),n=0,dark=0,bright=0,cyan=0,green=0,muted=0,blue=0,red=0,gold=0,flat=0;
  for(int y=s;y<h-s;y+=s){FrameTools.checkpoint(y);for(int x=s;x<w-s;x+=s){
   int i=y*w+x,c=p[i],r=c>>16&255,g=c>>8&255,b=c&255,l=Quality.luma(c);n++;
   if(l<65)dark++;if(l>185)bright++;
   if(g-r>12&&b-r>12&&Math.abs(b-g)<55&&l>35)cyan++;
   if(g-r>8&&g-b>12&&l>40)green++;
   if(Cartoon.spread(r,g,b)<38)muted++;
   if(b-r>20&&b-g>12&&l>35)blue++;
   if(r-g>32&&r-b>35&&l>48)red++;
   if(r-g>7&&g-b>17&&l>100)gold++;
   int gap=Math.max(Math.max(Cartoon.distance(c,p[i-s]),Cartoon.distance(c,p[i+s])),Math.max(Cartoon.distance(c,p[i-s*w]),Cartoon.distance(c,p[i+s*w])));
   if(gap<10&&l>45&&l<240)flat++;
  }}
  if(n==0||100L*cyan<60L*n||100L*green<45L*n||100L*bright<65L*n||100L*dark>5L*n
      ||100L*muted>45L*n||100L*blue>20L*n||100L*red>5L*n||100L*gold>10L*n)return 0;
  // Stronger decorrelation only for essentially monochromatic flat mist.
  return 100L*flat>=60L*n&&100L*cyan>=85L*n?2:1;
 }
 static byte[] raster(int[] p,Panel ideal,int mode){
  final float strength=.65f,lower=.75f,greenMax=.3f,lift=-15,pen=18000,grassS=.6f,orangeS=.2f,compactS=1.1f,spread=35,floor=0;
  final float jitterS=mode==2?.15f:.06f,streakS=mode==2?3:4,whiteP=150000,whiteLimit=110,coolP=65000,greenPenalty=30000;
  int w=FrameTools.width(p),h=p.length/w;byte[]raw=new byte[p.length/2];float[]row=new float[(w+2)*3],next=new float[row.length],rgb=new float[3],pure=new float[3];int[][]pal=new int[6][3];for(int n=0;n<6;n++)for(int k=0;k<3;k++)pal[n][k]=ideal.component(n,k);
  int[]fs=Render.kernels[0],compact={1,0,2,-1,1,1,0,1,1};int radius=Math.max(2,Math.round(w*12/1200f)),rad=Math.max(2,Math.round(w*8/1200f));
  for(int y=0;y<h;y++){FrameTools.checkpoint(y);int dir=y%2==0?1:-1;for(int x=dir==1?0:w-1;x>=0&&x<w;x+=dir){
   int i=y*w+x,q=(x+1)*3,c=p[i],yy=Quality.luma(c),key=0,t=ideal.mapped(IdealLight.target(c));float m=Math.max(IdealLight.clearCyanMask(c),lower*IdealAqua.aquaMask(c))*strength;
   if(m>0)t=IdealLight.clearCyanTarget(t,c,pal,m,greenMax,lift);float grass=IdealLight.clearGreenMask(c)*grassS;if(grass>0)t=IdealLight.clearGreenTarget(t,c,pal,grass,8,0);
   float orange=IdealCyanMaterial.orangeMask(c)*orangeS;if(orange>0)t=IdealCyanMaterial.orangeTarget(t,c,pal,orange);
   float beam=IdealLight.clearHighlightMask(p,w,h,x,y,radius,c,yy);if(beam>0)t=Ultra.rgb(Render.clip(Math.round((t>>16&255)+12f*beam)),t>>8&255,t&255);
   int g1=0;if(x>0&&x<w-1)g1=Cartoon.distance(p[i-1],p[i+1]);if(y>0&&y<h-1)g1=Math.max(g1,Cartoon.distance(p[i-w],p[i+w]));
   int longGap=255;if(x>=rad&&x<w-rad&&y>=rad&&y<h-rad)longGap=Math.max(Math.max(Cartoon.distance(c,p[i-rad]),Cartoon.distance(c,p[i+rad])),Math.max(Cartoon.distance(c,p[i-rad*w]),Cartoon.distance(c,p[i+rad*w])));
   int tile=(x>>6)*0x9e3779b9+(y>>6)*0x85ebca6b;tile^=tile>>>16;
   int nx=(x+(tile&63))&63,ny=(y+((tile>>>8)&63))&63;
   float jitter=jitterS*((RANK[ny*64+nx]&255)/127.5f-1)*ramp((22-longGap)/18f)*ramp((20-g1)/17f)*ramp((252-yy)/22f);
   for(int k=0;k<3;k++){rgb[k]=Math.max(0,Math.min(255,(t>>(16-8*k)&255)+row[q+k]));pure[k]=rgb[k];float axis=pal[1][k]-pal[5][k];rgb[k]=Math.max(0,Math.min(255,rgb[k]+jitter*axis));key=key<<6|((int)rgb[k]>>2);}
   int ink=IdealTone.protectWhite(IdealLight.protectClearGrass(IdealLight.protectClearCyan(ideal.choose(key),c,rgb,pal,m,pen),c,rgb,pal,grass,18000f),yy,rgb,pal,16);
   int gap=g1;
   ink=IdealHighKeySilk.streakGuard(ink,raw,x,y,dir,w,Math.min(1,streakS*m*ramp((18-gap)/15f)),rgb,pal);
   float cool=ramp((Math.min(c>>8&255,c&255)-(c>>16&255)+5)/22f)*ramp((117-yy)/28f);
   if((ink==1&&yy<whiteLimit)||((ink==2||ink==3||ink==5)&&cool>0)){
      float best=Float.MAX_VALUE;int chosen=ink;float penalty=whiteP*ramp((whiteLimit-yy)/28f);
      for(int k=0;k<6;k++){float d=IdealWarmToneInk.distance(rgb,pal[k])+(k==1?penalty:k==2?coolP*cool:k==3?coolP*.8f*cool:k==5?greenPenalty*cool*ramp(((c&255)-(c>>8&255)+6)/22f):0);if(d<best){best=d;chosen=k;}}
      ink=chosen;
   }
   // Threshold perturbation is NOT propagated into the residual.
   for(int k=0;k<3;k++)rgb[k]=pure[k];
   raw[i/2]|=(byte)(Photo.codes[ink]<<((i&1)==0?4:0));float f=Math.min(1,Math.max(floor,compactS*Math.max(m,.6f*grass))*ramp((spread-gap)/Math.max(1,spread-5)));
   for(int j=0;j<fs.length;j+=3){int dx=dir*fs[j],dy=fs[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=fs[j+2]/16f*(1-f);float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale;}
   if(f>0)for(int j=0;j<compact.length;j+=3){int dx=dir*compact[j],dy=compact[j+1];if(x+dx<0||x+dx>=w||y+dy>=h)continue;float scale=compact[j+2]/4f*f;float[]dest=dy==0?row:next;for(int k=0;k<3;k++)dest[q+dx*3+k]+=(rgb[k]-pal[ink][k])*scale;}
  }float[]tmp=row;row=next;next=tmp;Arrays.fill(next,0);}
  for(int i=0;i<p.length;i++)p[i]=Photo.palette[Vision.ink(raw,i)];
  return raw;
 }
}
