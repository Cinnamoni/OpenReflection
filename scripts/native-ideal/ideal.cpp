// SPDX-License-Identifier: GPL-3.0-only
#include <jni.h>
#include <algorithm>
#include <array>
#include <cstdint>
#include <vector>

namespace {
using U = std::uint32_t;
using Wide = std::uint64_t;
constexpr int indexStart = 18 + 3 * 262144;
struct Axis { int base, lo, hi, width; };
constexpr auto makeAxis() {
    std::array<Axis,256> a{};
    for(int v=0;v<256;++v){
        int i=std::min(62,((v+1)*63-1)/255);
        int l=i*255/63,h=(i+1)*255/63;
        a[v]={i,h-v,v-l,h-l};
    }
    return a;
}
constexpr auto axis=makeAxis();
Wide node(const unsigned char* p){
    return (Wide(p[0])<<32)|(Wide(p[1])<<16)|p[2];
}
Wide plane(const unsigned char* p,Axis y,Axis z){
    return (node(p)*z.lo+node(p+3)*z.hi)*y.lo+
           (node(p+192)*z.lo+node(p+195)*z.hi)*y.hi;
}
using V = float __attribute__((vector_size(16)));
using I = int __attribute__((vector_size(16)));
V mapped(const unsigned char* table,U c){
    Axis x=axis[c>>16&255],y=axis[c>>8&255],z=axis[c&255];
    auto p=table+18+x.base*12288+y.base*192+z.base*3;
    Wide sum=plane(p,y,z)*x.lo+plane(p+12288,y,z)*x.hi;
    U d=x.width*y.width*z.width;
    I channels={int(sum>>32),int(sum>>16&65535),int(sum&65535),0};
    channels+=int(d/2);
    switch(d){
        case 64: channels>>=6; break;
        case 80: channels/=80; break;
        case 100: channels/=100; break;
        default: channels/=125;
    }
    return __builtin_convertvector(channels,V);
}
constexpr U palette[]={0xff000000,0xffffffff,0xffffff00,0xffff0000,0xff0000ff,0xff00ff00};
constexpr int codes[]={0,1,2,3,5,6};
}

// Desktop benchmark only. Only the bundled, exact, full-strength Ideal base path.
extern "C" JNIEXPORT jboolean JNICALL
Java_org_openreflection_handoff_NativeIdeal_diffuse(JNIEnv* e,jclass,jintArray pixels,
        jbyteArray grid,jbyteArray packed,jint w){
    int size=e->GetArrayLength(pixels);
    if(w<2||w>1200||w%2||size%w||e->GetArrayLength(packed)!=size/2||
       e->GetArrayLength(grid)!=indexStart+262144)return JNI_FALSE;
    std::vector<unsigned char> table(indexStart+262144);
    e->GetByteArrayRegion(grid,0,table.size(),reinterpret_cast<jbyte*>(table.data()));
    if(e->ExceptionCheck())return JNI_FALSE;
    V inks[6];
    for(int k=0;k<6;k++)inks[k]=V{float(table[3*k]),float(table[3*k+1]),float(table[3*k+2]),0};
    // A fourth padding lane lets all three channels travel in one register.
    struct Pixel {V v;};
    std::vector<Pixel> row(w+2),next(row.size());
    std::vector<jint> src(w);
    std::vector<jbyte> out(w/2);
    for(int y=0;y<size/w;++y){
        e->GetIntArrayRegion(pixels,y*w,w,src.data());
        if(e->ExceptionCheck())return JNI_FALSE;
        std::fill(out.begin(),out.end(),0);
        int dir=y%2?-1:1;
        for(int x=dir>0?0:w-1;x>=0&&x<w;x+=dir){
            int pos=x+1;
            V rgb=mapped(table.data(),src[x])+row[pos].v;
            rgb=rgb<0.f?0.f:rgb;
            rgb=rgb>255.f?255.f:rgb;
            I q=__builtin_convertvector(rgb,I)>>2;
            int key=(q[0]<<12)|(q[1]<<6)|q[2];
            int ink=table[indexStart+key];
            if(ink>=6)return JNI_FALSE;
            src[x]=static_cast<jint>(palette[ink]);
            out[x/2]|=codes[ink]<<((x&1)?0:4);
            // One-pixel halos absorb off-image errors. Preserve Java addition order.
            V error=rgb-inks[ink];
            row[pos+dir].v+=error*(7.f/16);
            next[pos-dir].v+=error*(3.f/16);
            next[pos].v+=error*(5.f/16);
            next[pos+dir].v+=error*(1.f/16);
        }
        e->SetIntArrayRegion(pixels,y*w,w,src.data());
        e->SetByteArrayRegion(packed,y*w/2,w/2,out.data());
        if(e->ExceptionCheck())return JNI_FALSE;
        row.swap(next);
        std::fill(next.begin(),next.end(),Pixel{});
    }
    return JNI_TRUE;
}

// Branchless integer reductions for SIMD. Copy bounded chunks, never pin the JVM heap.
extern "C" JNIEXPORT void JNICALL
Java_org_openreflection_handoff_NativeIdeal_count(JNIEnv* e,jclass,jintArray pixels,
        jbyteArray packed,jint start,jint end,jintArray result,jboolean warm){
    if(start<0||end<start||end>e->GetArrayLength(pixels)||
       (end+1LL)/2>e->GetArrayLength(packed)||e->GetArrayLength(result)!=(warm?4:5)){
        e->ThrowNew(e->FindClass("java/lang/IllegalArgumentException"),"Invalid count range");
        return;
    }
    constexpr int block=4096;
    jint src[block],codesIn[block],totals[5]={};
    jbyte raw[block/2+1];
    while(start<end){
        int length=std::min(block,end-start);
        int odd=start&1;
        e->GetIntArrayRegion(pixels,start,length,src);
        e->GetByteArrayRegion(packed,start/2,(length+odd+1)/2,raw);
        if(e->ExceptionCheck())return;
        int i=0;
        if(odd){codesIn[0]=raw[0]&15;i=1;}
        for(;i+1<length;i+=2){
            unsigned char code=raw[(i+odd)/2];
            codesIn[i]=code>>4;
            codesIn[i+1]=code&15;
        }
        if(i<length)codesIn[i]=(raw[(i+odd)/2]>>4)&15;
        int a=0,b=0,c=0,d=0,f=0;
        #pragma omp simd reduction(+:a,b,c,d,f)
        for(int i=0;i<length;++i){
            int ink=codesIn[i];
            int red=src[i]>>16&255,g=src[i]>>8&255,blue=src[i]&255;
            int l=(54*red+183*g+19*blue+128)>>8;
            int skin=(l>=95)&(l<236)&(red-g>=7)&(red-g<=50)&(g-blue>=-5)&(g-blue<=38);
            if(warm){
                int low=(l<108)&(red-blue>10)&(g-blue>3);
                a+=low&(ink==5); b+=low&(ink==6);
                c+=skin&(ink==5); d+=skin&(ink==6);
            }else{
                int dark=(l<108)&(blue>=red-3)&(g>=red-5);
                int cool=(l>=108)&(blue-red>10)&(blue-g>4);
                int span=std::max(red,std::max(g,blue))-std::min(red,std::min(g,blue));
                int family=dark|cool|((l>=108)&(l<235)&(span<=18));
                a+=family&(ink==2); b+=family&(ink==6);
                c+=(l<64)&(ink==1); d+=dark&(ink==1);
                f+=(!family)&(!skin)&(l>100)&(g-blue>17)&(red-g>7)&(ink==2);
            }
        }
        totals[0]+=a;totals[1]+=b;totals[2]+=c;totals[3]+=d;totals[4]+=f;
        start+=length;
    }
    e->SetIntArrayRegion(result,0,warm?4:5,totals);
}
