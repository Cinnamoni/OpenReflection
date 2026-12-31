// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final home=HomeRefinementFixture();
  for(final hz in [60.0,90.0,120.0]){
    test('Frame budget and streaks at $hz Hz',(){
      final stats=app.OperationFrameStats(hz,lightweight:false);
      final limit=(1e6/hz).floor();
      stats.observeMicros(limit+1,limit+1,0);
      stats.observeMicros(0,0,limit+1);
      stats.observeMicros(limit,limit,0);
      stats.observeMicros(0,limit+1,0);
      expect(stats.overBudget,3);
      expect(stats.longestStreak,2);
      expect(stats.lateRaster,2);
      expect(stats.samples,4);
    });
  }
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
  testWidgets('Back resets inspection before leaving Review',(tester)async{
    home.size(tester,const Size(360,780));
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Center(child:Builder(builder:(ctx)=>TextButton(
      onPressed:()=>Navigator.push(ctx,MaterialPageRoute<void>(builder:(_)=>
        app.Review(home.png,'Review photo',hardware:'other',conserveMotion:true))),
      child:const Text('Open')))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final art=find.byKey(const ValueKey('transfer-artwork'));
    final zoom=find.byKey(const ValueKey('review-zoom-actions'));
    expect(find.bySemanticsLabel(app.tr('Rendered preview')),findsOneWidget);
    Future<void> activate(String name)async{
      final actions=tester.widget<Semantics>(zoom).properties.customSemanticsActions!;
      actions.entries.singleWhere((e)=>e.key.label==app.tr(name)).value();
      await tester.pumpAndSettle();
    }
    await activate('Zoom in');
    expect(tester.widget<InteractiveViewer>(find.byType(InteractiveViewer))
      .transformationController!.value.getMaxScaleOnAxis(),2);
    await activate('Zoom out');
    final tapPoint=tester.getCenter(art)+const Offset(24,-16);
    await tester.tapAt(tapPoint);
    await tester.pump(const Duration(milliseconds:80));
    await tester.tapAt(tapPoint);
    await tester.pumpAndSettle();
    double scale()=>tester.widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!.value.getMaxScaleOnAxis();
    expect(scale(),2);
    Offset focus(){
      final view=find.byType(InteractiveViewer);
      final size=tester.getSize(view);
      final point=tester.widget<InteractiveViewer>(view).transformationController!
        .toScene(size.center(Offset.zero));
      return Offset(point.dx/size.width,point.dy/size.height);
    }
    final original=focus();
    tester.view.physicalSize=const Size(780,360);
    await tester.pumpAndSettle();
    expect((focus()-original).distance,lessThan(.001));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect((focus()-original).distance,lessThan(.001));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(scale(),1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(art,findsNothing);
  },variant:TargetPlatformVariant.only(TargetPlatform.android));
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
