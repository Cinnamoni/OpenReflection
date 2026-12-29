// SPDX-License-Identifier: GPL-3.0-only
#include "openreflection_preview_geometry.h"
#include <cmath>
#include <iostream>

using namespace openreflection_preview;
namespace {
bool Near(double a,double b) {return std::abs(a-b)<.000001;}
}
int main() {
  const auto fit=Rectangle({},600,600);
  if(!Near(fit.width,450)||!Near(fit.height,600)||
      !Near(fit.x,75)||!Near(fit.y,0))return 1;
  const auto native=Rectangle({1,.5,.5},600,600);
  if(!Near(native.width,1200)||!Near(native.height,1600))return 2;
  const auto zoom=ZoomAt({1,.5,.5},600,600,2,150,240);
  const auto before=Rectangle({1,.5,.5},600,600);
  const auto after=Rectangle(zoom,600,600);
  if(!Near((150-before.x)/before.width,(150-after.x)/after.width)||
      !Near((240-before.y)/before.height,(240-after.y)/after.height))return 3;
  const auto panned=Pan({1,.5,.5},600,600,100,80);
  const auto moved=Rectangle(panned,600,600);
  if(!Near(moved.x-native.x,100)||!Near(moved.y-native.y,80))return 4;
  const auto edge=Rectangle(Pan({1,.5,.5},600,600,99999,99999),600,600);
  if(!Near(edge.x,0)||!Near(edge.y,0))return 5;
  const auto undersized=Rectangle({.1,.99,.01},600,600);
  if(!Near(undersized.x,240)||!Near(undersized.y,220))return 6;
  if(!Near(ZoomAt({1,.5,.5},600,600,100,300,300).zoom,4))return 7;
  if(!Near(ZoomAt({1,.5,.5},600,600,.0001,300,300).zoom,.1))return 8;
  const auto left=WorkAreaPlacement(-1920,-180,0,860);
  if(left.x!=-1728||left.y!=-76||left.width!=1536||left.height!=832)return 9;
  const auto tiny=WorkAreaPlacement(0,0,1,1);
  if(tiny.width!=1||tiny.height!=1)return 10;
  if(WorkAreaPlacement(1,1,0,0).width!=0)return 11;
  std::cout << "Detached preview geometry: Fit, 100%, anchored zoom, synchronized pan and bounds passed\n";
}
