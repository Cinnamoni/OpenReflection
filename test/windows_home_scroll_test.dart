// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixture=HomeRefinementFixture();
  testWidgets('Windows Home keeps thumbnail decoding enabled during fast scrolling',(tester)async{
    fixture.size(tester,const Size(1200,720));
    fixture.mock(count:48);
    app.main();
    await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('home-project-gallery'));
    final scroll=find.descendant(of:grid,matching:find.byType(Scrollable)).first;
    final state=tester.state<ScrollableState>(scroll);
    expect(state.position.maxScrollExtent,greaterThan(0));
    for(final velocity in [10000.0,-10000.0]){
      expect(state.position.physics.recommendDeferredLoading(
        velocity,state.position,state.context),isFalse);
      await tester.fling(grid,Offset(0,-velocity.sign*400),velocity.abs());
      await tester.pumpAndSettle();
      expect(find.descendant(of:grid,matching:find.byType(Image)),findsWidgets);
      expect(tester.takeException(),isNull);
    }
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('Windows paints the project when both preview requests fail',(tester)async{
    fixture.size(tester,const Size(1200,720));
    fixture.calls.clear();
    fixture.recoveryPng=fixture.png;
    fixture.homeOriginal=(_)async=>null;
    addTearDown((){fixture.recoveryPng=null;fixture.homeOriginal=null;});
    fixture.mock(count:2,lazyProjects:true,failProjectThumb:'a');
    app.main();
    await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('home-open-project-a'));
    await expectDecoded(tester,tile);
    expect(fixture.calls.any((c)=>c.method=='desktopThumbnailSource'&&c.arguments['source']=='a'&&c.arguments['edge']>0),isTrue);
    expect(fixture.calls.any((c)=>c.method=='openProject'),isFalse);
    expect(tester.takeException(),isNull);
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('Windows paints the inline thumbnail until the original decodes',(tester)async{
    fixture.size(tester,const Size(1200,720));
    final pending=Completer<Uint8List?>();
    fixture.homeOriginal=(_)=>pending.future;
    addTearDown((){fixture.homeOriginal=null;});
    fixture.mock(count:2);
    app.main();
    await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('home-open-project-a'));
    await expectDecoded(tester,tile);
    final preview=find.descendant(of:tile,matching:find.byWidgetPredicate(
      (w)=>w is Image&&w.image is ResizeImage));
    expect(preview,findsOneWidget);
    pending.complete(fixture.png);
    await tester.pumpAndSettle();
    // The fallback stays mounted inside the original's frameBuilder while
    // the engine decodes. A decoded fallback alone cannot prove handoff.
    for(int i=0;i<40&&preview.evaluate().isNotEmpty;i++){
      await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:25)));
      await tester.pump();
    }
    expect(preview,findsNothing);
    await expectDecoded(tester,tile);
    expect(tester.widget<Image>(find.descendant(of:tile,matching:find.byType(Image))).image,
      isA<MemoryImage>());
    expect(tester.takeException(),isNull);
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}

Future<void> expectDecoded(WidgetTester tester,Finder tile)async{
  final decoded=find.descendant(of:tile,matching:find.byWidgetPredicate(
    (w)=>w is RawImage&&w.image!=null));
  for(int i=0;i<40&&decoded.evaluate().isEmpty;i++){
    await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:25)));
    await tester.pump();
  }
  expect(decoded,findsOneWidget);
}
