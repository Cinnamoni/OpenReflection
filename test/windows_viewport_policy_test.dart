// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  test('Snap and full workspace boundaries stay disjoint',(){
    for(final width in [899.0,900.0,1079.0,1080.0]){
      final size=Size(width,600);
      expect(app.DesktopWorkspaceLayout.snapped(size,16),width>=900&&width<1080);
      expect(app.DesktopWorkspaceLayout.fits(size,16),width>=1080);
      expect(app.DesktopWorkspaceLayout.snapped(size,24),isFalse);
    }
  });
  test('Monitor changes are reversible and drag widths round trip',(){
    const layout=app.DesktopWorkspaceLayout();
    final saved=layout.toJson();
    const tall=Size(1080,1920),wide=Size(3440,1440);
    expect(layout.forViewport(tall).inspectorWidth,lessThan(350));
    expect(layout.forViewport(wide).inspectorWidth,greaterThan(350));
    for(final size in [tall,wide,const Size(1440,960),const Size(5120,1440)]){
      for(final navigation in [true,false]){
        for(final width in navigation ? [160.0,190.0,235.0,260.0]:[320.0,350.0,420.0,480.0]){
          final visible=app.DesktopWorkspaceLayout.panelWidth(size,navigation,width);
          expect(app.DesktopWorkspaceLayout.panelWidth(size,navigation,visible,inverse:true),closeTo(width,.001));
        }
      }
      final g=layout.forViewport(size).geometry(size.width);
      expect(g.centre,greaterThanOrEqualTo(360));
      expect(g.navigation+g.inspector+g.centre+16,closeTo(size.width,.001));
    }
    expect(layout.toJson(),saved);
    expect(layout.forViewport(const Size(1440,960)).toJson(),saved);
  });
}
