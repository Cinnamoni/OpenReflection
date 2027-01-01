// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main() {
  final fixtures=HomeRefinementFixture();
  for(final (viewport,scale,language,cutout) in [
    (const Size(393,851),1.0,'en',false),
    (const Size(320,780),2.0,'ar',true),
  ]) {
    testWidgets('Android Home shelf range has localised semantics without changing layout ($language)',(tester)async{
      fixtures.size(tester,viewport,scale:scale);
      final padding=cutout?const FakeViewPadding(left:18,top:32,right:10,bottom:24):const FakeViewPadding();
      tester.view.padding=padding;
      tester.view.viewPadding=padding;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      fixtures.mock(code:language,count:20,savedCount:20,animationMode:'Off');
      final semantics=tester.ensureSemantics();
      try{
        app.main();await tester.pumpAndSettle();
        final dashboard=find.byKey(const ValueKey('home-dashboard'));
        final vertical=find.descendant(of:dashboard,matching:find.byType(Scrollable)).first;
        Future<void> reveal(Finder target,{bool above=false})async{
          // After paging, a lazy Home heading/tab can be above the current
          // viewport. Browse back to it rather than scrolling past the shelf.
          if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,above?-120:120,scrollable:vertical);
          await tester.ensureVisible(target);await tester.pumpAndSettle();
          expect(target.hitTestable(),findsOneWidget);
        }
        String label(int first,int last)=>app.trFormat('{current} of {total}',{'current':'$first–$last','total':20});
        Future<void> verify(bool recent,int first,int last)async{
          final range=find.byKey(ValueKey(recent?'home-recent-range':'home-saved-range'));
          await reveal(range);
          expect(tester.widget<Text>(range).data,'$first–$last / 20');
          // A single read-only semantic node replaces the abbreviated painted
          // fraction, without adding another label or a noisy live region.
          final spoken=find.bySemanticsLabel(label(first,last));
          expect(spoken,findsOneWidget);
          expect(find.bySemanticsLabel('$first–$last / 20'),findsNothing);
          final data=tester.getSemantics(spoken).getSemanticsData();
          expect(data.label,label(first,last));
          expect(data.hasFlag(SemanticsFlag.isLiveRegion),isFalse);
          final gallery=find.byKey(ValueKey(recent?'home-project-gallery':'home-saved-gallery'));
          final gallerySize=tester.getSize(gallery);
          expect(gallerySize.height,closeTo((gallerySize.width-8)/2*4/3,1));
          final rangeRect=tester.getRect(range);
          expect(rangeRect.left,greaterThanOrEqualTo(padding.left));
          expect(rangeRect.right,lessThanOrEqualTo(viewport.width-padding.right));
          expect(Directionality.of(tester.element(range)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
        }
        Future<void> page(bool recent,bool forward)async{
          final button=find.byKey(ValueKey('home-${recent?'recent':'saved'}-${forward?'next':'previous'}'));
          await reveal(button);
          expect(tester.getSize(button).height,greaterThanOrEqualTo(48));
          expect(tester.getSize(button).width,greaterThanOrEqualTo(48));
          expect(tester.widget<IconButton>(button).tooltip,app.tr(
            '${forward?'Next':'Previous'} ${recent?'projects':'photos'}'));
          await tester.tap(button);await tester.pumpAndSettle();
        }
        await verify(true,1,2);
        fixtures.calls.clear();
        await page(true,true);await verify(true,3,4);
        final favourite=find.byKey(const ValueKey('home-favourites'));
        await reveal(favourite,above:true);await tester.tap(favourite);await tester.pumpAndSettle();
        await verify(false,1,2);
        await page(false,true);await verify(false,3,4);
        await page(false,false);await verify(false,1,2);
        final recent=find.byKey(const ValueKey('home-recent'));
        await reveal(recent,above:true);await tester.tap(recent);await tester.pumpAndSettle();
        await verify(true,3,4);
        await page(true,false);await verify(true,1,2);
        expect(fixtures.calls.where((call)=>const [
          'openProject','pick','draft','render','saveProject','projectTags',
          'removeProject','remove','star','libraryTrash','libraryPurge'
        ].contains(call.method)),isEmpty);
        expect(tester.takeException(),isNull);
      }finally{semantics.dispose();}
    },variant:TargetPlatformVariant.only(TargetPlatform.android));
  }

  testWidgets('Compact Windows Home retains its existing visual range semantics',(tester)async{
    fixtures.size(tester,const Size(680,820));
    fixtures.mock(count:20,animationMode:'Off');
    final semantics=tester.ensureSemantics();
    try{
      app.main();await tester.pumpAndSettle();
      final range=find.byKey(const ValueKey('home-recent-range'));
      await tester.ensureVisible(range);await tester.pumpAndSettle();
      expect(tester.widget<Text>(range).data,'1–3 / 20');
      expect(find.bySemanticsLabel('1–3 / 20'),findsOneWidget);
      expect(find.bySemanticsLabel('1–3 of 20'),findsNothing);
      expect(tester.takeException(),isNull);
    }finally{semantics.dispose();}
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}
