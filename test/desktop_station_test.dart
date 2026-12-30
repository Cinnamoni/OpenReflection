// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart';

void main(){
  test('physical pixel zoom accounts for Windows display scaling',(){
    expect(desktopPixelZoom(480,1.25,100),2);
    expect(desktopPixelZoom(600,2,100),1);
    expect(desktopPixelZoom(300,1,200),8);
  });
  test('navigator follows the inspected point in the opposite direction',(){
    expect(desktopNavigatorRect(2,const Offset(.5,-.5)),const Rect.fromLTWH(0,.5,.5,.5));
  });
  test('strip supports reverse ranges and removing stale selections',(){
    const ids=['a','b','c'];
    expect(desktopStripSelection(ids,{'deleted'},'c','a',range:true,additive:true),ids.toSet());
    expect(desktopStripSelection(ids,{'b'},'a','b',range:false,additive:true),isEmpty);
  });
  test('all workspace presets round trip through stored settings',(){
    expect(desktopStationLayouts.length,7);
    for(final layout in desktopStationLayouts.values){
      expect(DesktopWorkspaceLayout.fromJson(layout.toJson()).toJson(),layout.toJson());
      expect(layout.geometry(1080).centre,greaterThanOrEqualTo(360));
    }
  });
}
