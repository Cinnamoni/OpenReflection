// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show SemanticsAction,SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixtures=HomeRefinementFixture();
  for(final (viewport,scale,language,shelf) in [
    (const Size(393,851),1.0,'en','home-favourites'),
    (const Size(320,780),2.0,'ar','home-sent'),
  ]){
    testWidgets('Android Home Library heading has one accessible button $language',(tester)async{
      fixtures.size(tester,viewport,scale:scale);
      fixtures.mock(code:language,count:20,libraryIndex:'{"tags":{},"trash":[],"photos":[],"projects":[]}');
      final semantics=tester.ensureSemantics();
      try{
        app.main();await tester.pumpAndSettle();
        final tab=find.byKey(ValueKey(shelf));
        final dashboard=find.byKey(const ValueKey('home-dashboard'));
        final scrollable=find.descendant(of:dashboard,matching:find.byType(Scrollable)).first;
        // Large accessibility text may put the shelf below the initial
        // lazy viewport. Browse vertically as a phone user would.
        if(tab.evaluate().isEmpty)await tester.scrollUntilVisible(tab,120,scrollable:scrollable);
        await tester.ensureVisible(tab);await tester.pumpAndSettle();
        await tester.tap(tab);await tester.pumpAndSettle();
        final heading=find.byKey(const ValueKey('android-home-library-heading-semantics'));
        if(heading.evaluate().isEmpty)await tester.scrollUntilVisible(heading,120,scrollable:scrollable);
        await tester.ensureVisible(heading);await tester.pumpAndSettle();
        expect(heading.hitTestable(),findsOneWidget);
        expect(tester.getSize(heading).height,greaterThanOrEqualTo(48));
        final node=tester.getSemantics(heading);
        final data=node.getSemanticsData();
        expect(data.label,app.tr('Manage library'));
        expect(data.hasFlag(SemanticsFlag.isButton),isTrue);
        expect(data.hasFlag(SemanticsFlag.isEnabled),isTrue);
        expect(data.hasAction(SemanticsAction.tap),isTrue);
        expect(find.bySemanticsLabel(app.tr('Manage library')),findsOneWidget);
        // Activate by the accessibility action itself rather than a touch.
        tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id,SemanticsAction.tap);
        await tester.pumpAndSettle();
        expect(heading,findsNothing);
        expect(fixtures.calls.where((call)=>call.method=='libraryIndex'),isNotEmpty);
        await tester.binding.handlePopRoute();await tester.pumpAndSettle();
        expect(heading,findsOneWidget);
        expect(fixtures.calls.where((call)=>['pick','render','draft','saveProject','openProject','removeProject','remove','saved'].contains(call.method)),isEmpty);
        expect(tester.takeException(),isNull);
      }finally{semantics.dispose();}
    },variant:TargetPlatformVariant.only(TargetPlatform.android));
  }
}
