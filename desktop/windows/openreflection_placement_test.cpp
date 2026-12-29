// SPDX-License-Identifier: GPL-3.0-only
#include "openreflection_placement.h"
#include <chrono>
#include <iostream>

int main() {
  using namespace desktop_placement;
  constexpr std::uint32_t visibility=0x10000000u;
  const auto windowed=WindowedStyle(visibility|kTransientShowState|kSnapChrome);
  if(windowed!=(visibility|kSnapChrome))return 7;
  if(FullScreenStyle(windowed)!=visibility)return 8;
  if(WindowedStyle(FullScreenStyle(windowed))!=windowed)return 9;
  const Bounds primary{0,0,1920,1040}, left{-3840,-300,0,1780};
  const Bounds saved{50,72,1330,872};
  auto b=Restore(saved,primary,left,96,192);
  if(b.left!=-3740 || b.top!=-156 || b.right!=-1180 || b.bottom!=1444)return 1;
  b=Restore(b,left,primary,192,96);
  if(b.left!=50 || b.top!=72 || b.right!=1330 || b.bottom!=872)return 2;
  b=Restore({-500,-400,2500,1700},primary,primary,96,96);
  if(b.left || b.top || b.right!=1920 || b.bottom!=1040)return 3;
  if(Valid({-2147483648LL,0,2147483647,800}) || Valid({0,0,319,600}))return 4;
  b=Restore(saved,primary,primary,0,144);
  if(b.right!=1330 || b.bottom!=872)return 5;
  const auto start=std::chrono::steady_clock::now();
  for(int i=0;i<100000;++i){
    const Bounds work{-5120,0,0,1400};
    b=Restore({i-50000,i-40000,i-48720,i-39200},primary,work,96,96+(i%5)*24);
    if(!Valid(b)||b.left<work.left||b.top<0||b.right>0||b.bottom>1400)return 6;
  }
  std::cout<<"100000 placement checks (us): "<<std::chrono::duration_cast<
    std::chrono::microseconds>(std::chrono::steady_clock::now()-start).count()<<'\n';
}
