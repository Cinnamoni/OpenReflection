// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  final windows=TargetPlatformVariant.only(TargetPlatform.windows);
  Finder by(String name)=>find.byKey(ValueKey(name));

  for(final (dpr,code) in [(1.0,'en'),(1.25,'en'),(2.0,'ar')]){
    testWidgets('Windows Home shelves have one idle mouse-draggable scrollbar ($dpr DPI, $code)',(tester)async{
      f.size(tester,Size(1280*dpr,800*dpr));
      tester.view.devicePixelRatio=dpr;
      f.mock(count:60,savedCount:60,code:code,animationMode:'Off');
      app.main();await tester.pumpAndSettle();

      for(final (tab,projects,firstId) in [
        ('home-recent',true,'home-open-project-a'),
        ('home-favourites',false,'home-saved-photo-f0.e13'),
        ('home-sent',false,'home-saved-photo-s0.e13'),
      ]){
        await tester.tap(by(tab));await tester.pumpAndSettle();
        final bar=by(projects?'windows-home-project-scrollbar':'windows-home-saved-scrollbar');
        final grid=by(projects?'home-project-gallery':'home-saved-gallery');
        expect(bar,findsOneWidget);expect(grid,findsOneWidget);
        final scrollbar=tester.widget<Scrollbar>(bar);
        expect(scrollbar.thumbVisibility,isTrue);
        expect(scrollbar.interactive,isTrue);
        expect(scrollbar.thickness,8);
        expect(scrollbar.scrollbarOrientation,
          code=='ar'?ScrollbarOrientation.left:ScrollbarOrientation.right);
        expect(scrollbar.controller,tester.widget<GridView>(grid).controller);
        expect(find.descendant(of:bar,matching:find.byWidgetPredicate((w)=>w is RawScrollbar)),
          findsOneWidget,reason:'Material builds one internal RawScrollbar; do not also add an automatic scrollbar.');
        final pos=scrollbar.controller!.position;
        expect(pos.maxScrollExtent,greaterThan(0));
        expect(pos.pixels,0);
        expect(by(firstId),findsOneWidget);

        // Test the actual idle thumb in the trailing gutter, not simply the
        // controller. The first drag must work without a preceding wheel move.
        final bounds=tester.getRect(bar);
        final thumb=Offset(code=='ar'?bounds.left+4:bounds.right-4,bounds.top+12);
        await tester.dragFrom(thumb,const Offset(0,100),kind:PointerDeviceKind.mouse);
        await tester.pumpAndSettle();
        expect(pos.pixels,greaterThan(0),reason:'Dragging the thumb scrolls the artwork grid.');
        final moved=pos.pixels;
        await tester.sendEventToBinding(PointerScrollEvent(
          position:bounds.center,scrollDelta:const Offset(0,-180)));
        await tester.pumpAndSettle();
        expect(pos.pixels,lessThan(moved),reason:'Ordinary reverse wheel scrolling still works.');
        pos.jumpTo(0);await tester.pumpAndSettle();
        expect(by(firstId),findsOneWidget);
        expect(tester.takeException(),isNull);
      }
      // The horizontal compact workflow is unchanged and does not receive
      // the wide-grid scrollbar. Expanding restores it for the same shelf.
      tester.view.physicalSize=Size(700*dpr,800*dpr);
      await tester.pumpAndSettle();
      expect(by('windows-home-saved-scrollbar'),findsNothing);
      tester.view.physicalSize=Size(1280*dpr,800*dpr);
      await tester.pumpAndSettle();
      expect(by('windows-home-saved-scrollbar'),findsOneWidget);
      expect(tester.takeException(),isNull);
    },variant:windows);
  }

  testWidgets('Windows short artwork collection has no scrolling extent',(tester)async{
    f.size(tester,const Size(1440,900));
    f.mock(count:2,animationMode:'Off');
    app.main();await tester.pumpAndSettle();
    final bar=tester.widget<Scrollbar>(by('windows-home-project-scrollbar'));
    expect(bar.controller!.position.maxScrollExtent,0);
    expect(by('home-open-project-a'),findsOneWidget);
    expect(by('home-open-project-b'),findsOneWidget);
    expect(tester.takeException(),isNull);
  },variant:windows);

  testWidgets('Android Home retains its horizontal artwork shelf',(tester)async{
    f.size(tester,const Size(393,851));
    f.mock(count:24,animationMode:'Off');
    app.main();await tester.pumpAndSettle();
    expect(by('windows-home-project-scrollbar'),findsNothing);
    expect(by('windows-home-saved-scrollbar'),findsNothing);
    expect(tester.takeException(),isNull);
  },variant:TargetPlatformVariant.only(TargetPlatform.android));
}
