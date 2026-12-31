// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final home=HomeRefinementFixture();
  testWidgets('Landscape Home spends available width on artwork',(tester)async{
    home.size(tester,const Size(880,420));
    home.mock(count:8,animationMode:'Off');
    app.main();
    await tester.pumpAndSettle();
    final row=tester.getRect(find.byKey(const ValueKey('home-landscape-layout')));
    final heading=tester.getRect(find.byKey(const ValueKey('home-library-heading-action')));
    final create=tester.getRect(find.byKey(const ValueKey('home-choose-photo')));
    expect(row.width,greaterThan(800));
    expect(heading.height,greaterThanOrEqualTo(48));
    expect(heading.left,greaterThan(create.right));
    expect(tester.takeException(),isNull);
  });
  for(final pro in [false,true]){
    testWidgets('Short phone preserves editor actions pro=$pro',(tester)async{
      home.size(tester,const Size(360,640));
      home.mock(proEdit:pro,animationMode:'Off');
      app.main();
      await tester.pumpAndSettle();
      final open=find.byKey(const ValueKey('home-choose-photo'));
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(tester.widget<AppBar>(find.byType(AppBar).last).toolbarHeight,48);
      for(final name in ['Home','Undo','Tools']){
        final rect=tester.getRect(find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip==name).last);
        expect(rect.shortestSide,greaterThanOrEqualTo(48));
      }
      final artwork=tester.getRect(find.byKey(const ValueKey('editor-artwork-scale')));
      expect(artwork.height,greaterThan(200));
      expect(artwork.top,greaterThanOrEqualTo(48));
      expect(tester.takeException(),isNull);
    },variant:TargetPlatformVariant.only(TargetPlatform.android));
  }
}
