// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show SemanticsAction,SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (viewport,scale,code,cutout) in [
    (const Size(393,851),1.0,'en',false),
    (const Size(320,780),2.0,'ar',true),
  ])testWidgets('Populated Android Recent Library heading uses its existing full title/count area ($code)',(tester)async{
    f.size(tester,viewport,scale:scale);
    final padding=cutout?const FakeViewPadding(left:18,top:32,right:10,bottom:24):const FakeViewPadding();
    tester.view.padding=padding;tester.view.viewPadding=padding;
    addTearDown(tester.view.resetPadding);addTearDown(tester.view.resetViewPadding);
    f.mock(code:code,count:20,animationMode:'Off',
      libraryIndex:'{"tags":{},"trash":[],"photos":[],"projects":[]}');
    final semantics=tester.ensureSemantics();
    try{
      app.main();await tester.pumpAndSettle();
      final dashboard=find.byKey(const ValueKey('home-dashboard'));
      final vertical=find.descendant(of:dashboard,matching:find.byType(Scrollable)).first;
      final action=find.byKey(const ValueKey('home-library-heading-action'));
      final headingSemantics=find.byKey(const ValueKey('android-home-library-heading-semantics'));
      final title=find.byKey(const ValueKey('home-library-heading'));
      final count=find.byKey(const ValueKey('home-project-count'));
      final manage=find.widgetWithText(TextButton,app.tr('Manage'));
      final gallery=find.byKey(const ValueKey('home-project-gallery'));
      Future<void> reveal(Finder target,{bool above=false})async{
        if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,above?-120:120,scrollable:vertical);
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
      }
      double contentTop(Finder target)=>tester.getTopLeft(target).dy+
        tester.state<ScrollableState>(vertical).position.pixels;
      await reveal(gallery);
      final artTop=contentTop(gallery),artSize=tester.getSize(gallery);
      await reveal(action,above:true);
      final bounds=tester.getRect(action),titleBounds=tester.getRect(title),countBounds=tester.getRect(count);
      print('Recent heading measured geometry $code: action=${bounds.size}, titleTop=${contentTop(title)}, countTop=${contentTop(count)}, artTop=$artTop, art=$artSize');
      // The matched baseline has the same painted title/count and artwork
      // positions, but only the title's smaller rectangle was actionable.
      expect(contentTop(title),closeTo(code=='ar'?782:267.5,.1));
      expect(contentTop(count),closeTo(code=='ar'?886:295.5,.1));
      expect(artTop,closeTo(code=='ar'?1145:438.7142857142857,.1));
      expect(bounds.width,greaterThanOrEqualTo(48));
      expect(bounds.height,greaterThanOrEqualTo(48));
      expect(bounds.left,greaterThanOrEqualTo(padding.left));
      expect(bounds.right,lessThanOrEqualTo(viewport.width-padding.right));
      expect(bounds.contains(titleBounds.center),isTrue);
      expect(bounds.contains(countBounds.center),isTrue);
      expect(bounds.overlaps(tester.getRect(manage)),isFalse);
      expect(Directionality.of(tester.element(action)),code=='ar'?TextDirection.rtl:TextDirection.ltr);
      final node=tester.getSemantics(headingSemantics),data=node.getSemanticsData();
      expect(data.label,app.tr('Manage library'));
      expect(data.value,tester.widget<Text>(count).data);
      expect(data.hasFlag(SemanticsFlag.isButton),isTrue);
      expect(data.hasFlag(SemanticsFlag.isEnabled),isTrue);
      expect(data.hasAction(SemanticsAction.tap),isTrue);
      expect(find.bySemanticsLabel(app.tr('Manage library')),findsOneWidget);
      expect(artSize.height,closeTo((artSize.width-8)/2*4/3,1));
      if(scale==1)expect(artTop,lessThan(440));
      f.calls.clear();
      // The count was previously a tiny independent visual caption. Use
      // the full combined target, including that existing space.
      await tester.tapAt(countBounds.center);await tester.pumpAndSettle();
      expect(f.calls.where((c)=>c.method=='libraryIndex'),isNotEmpty);
      expect(dashboard,findsNothing);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      await reveal(action,above:true);
      final fresh=tester.getSemantics(headingSemantics);
      tester.binding.pipelineOwner.semanticsOwner!.performAction(fresh.id,SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(dashboard,findsNothing);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(f.calls.where((c)=>['openProject','pick','draft','render','saveProject','projectTags','removeProject','remove','libraryEdit'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
    }finally{semantics.dispose();}
  },variant:TargetPlatformVariant.only(TargetPlatform.android));
}
