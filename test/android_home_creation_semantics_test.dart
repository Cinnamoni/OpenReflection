// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show SemanticsAction,SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixtures=HomeRefinementFixture();
  for(final (viewport,scale,language) in [
    (const Size(393,851),1.0,'en'),
    (const Size(320,780),2.0,'ar'),
  ]){
    testWidgets('Android Home creation cards have distinct accessible actions $language',(tester)async{
      fixtures.size(tester,viewport,scale:scale);
      fixtures.mock(code:language,count:20,photoPickFailure:'cancel');
      final semantics=tester.ensureSemantics();
      try{
        app.main();await tester.pumpAndSettle();
        final dashboard=find.byKey(const ValueKey('home-dashboard'));
        Future<void> activate(String key,String label,String detail)async{
          final action=find.byKey(ValueKey('$key-semantics'));
          if(action.evaluate().isEmpty)await tester.scrollUntilVisible(action,120,
            scrollable:find.descendant(of:dashboard,matching:find.byType(Scrollable)).first);
          await tester.ensureVisible(action);await tester.pumpAndSettle();
          expect(action.hitTestable(),findsOneWidget);
          final size=tester.getSize(action);
          expect(size.height,greaterThanOrEqualTo(48));
          expect(size.width,greaterThanOrEqualTo(48));
          final node=tester.getSemantics(action),data=node.getSemanticsData();
          expect(data.label,app.tr(label));
          expect(data.hint,app.tr(detail));
          expect(find.bySemanticsLabel(app.tr(label)),findsOneWidget);
          expect(data.hasFlag(SemanticsFlag.isButton),isTrue);
          expect(data.hasFlag(SemanticsFlag.isEnabled),isTrue);
          expect(data.hasAction(SemanticsAction.tap),isTrue);
          tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id,SemanticsAction.tap);
          await tester.pumpAndSettle();
        }
        await activate('home-choose-photo','Choose photo','Single photo');
        expect(fixtures.calls.where((call)=>call.method=='pick').length,1);
        expect(dashboard,findsOneWidget);
        await activate('home-create-collage','Create collage','2–12 photos');
        expect(find.byType(app.LayoutEditor),findsOneWidget);
        expect(fixtures.calls.where((call)=>call.method=='pick').length,1);
        await tester.binding.handlePopRoute();await tester.pumpAndSettle();
        expect(dashboard,findsOneWidget);
        expect(find.byType(app.LayoutEditor),findsNothing);
        expect(fixtures.calls.where((call)=>['render','draft','saveProject','openProject','removeProject'].contains(call.method)),isEmpty);
        expect(tester.takeException(),isNull);
      }finally{semantics.dispose();}
    },variant:TargetPlatformVariant.only(TargetPlatform.android));
  }
}
