// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show SemanticsAction,SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixtures=HomeRefinementFixture();
  for(final (viewport,scale,language,title) in [
    (const Size(393,851),1.0,'en','Sunflower study'),
    (const Size(320,780),2.0,'ar','دراسة عباد الشمس'),
  ]){
    testWidgets('Android Continue editing identifies and opens the latest project $language',(tester)async{
      fixtures.size(tester,viewport,scale:scale);
      fixtures.mock(code:language,count:20,customTags:{'a':{'name':title}});
      final semantics=tester.ensureSemantics();
      try{
        app.main();await tester.pumpAndSettle();
        final action=find.byKey(const ValueKey('android-home-continue-semantics'));
        final dashboard=find.byKey(const ValueKey('home-dashboard'));
        if(action.evaluate().isEmpty)await tester.scrollUntilVisible(action,120,
          scrollable:find.descendant(of:dashboard,matching:find.byType(Scrollable)).first);
        await tester.ensureVisible(action);await tester.pumpAndSettle();
        expect(action.hitTestable(),findsOneWidget);
        final node=tester.getSemantics(action),data=node.getSemanticsData();
        final label='${app.tr('Continue editing')}: $title';
        expect(data.label,label);
        expect(find.bySemanticsLabel(label),findsOneWidget);
        expect(data.hasFlag(SemanticsFlag.isButton),isTrue);
        expect(data.hasFlag(SemanticsFlag.isEnabled),isTrue);
        expect(data.hasAction(SemanticsAction.tap),isTrue);
        expect(fixtures.calls.where((call)=>['openProject','render','draft','saveProject'].contains(call.method)),isEmpty);
        tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id,SemanticsAction.tap);
        await tester.pumpAndSettle();
        expect(fixtures.calls.where((call)=>call.method=='openProject').map((call)=>call.arguments),['a']);
        // The narrow editor may present Done as an icon. Assert the
        // actual editor proof pane and that Home has been replaced.
        expect(find.byKey(const ValueKey('auto-preview-pane')),findsOneWidget);
        expect(dashboard,findsNothing);
        expect(tester.takeException(),isNull);
      }finally{semantics.dispose();}
    },variant:TargetPlatformVariant.only(TargetPlatform.android));
  }
}
