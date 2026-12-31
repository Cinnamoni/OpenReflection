// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show SemanticsAction,SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixtures=HomeRefinementFixture();
  for(final (viewport,scale,language,hardware,name) in [
    (const Size(393,851),1.0,'en','skipper','Skipper · 13.3″'),
    (const Size(320,780),2.0,'ar','other','Other'),
  ]){
    testWidgets('Android Home frame chooser announces action and current device $language',(tester)async{
      fixtures.size(tester,viewport,scale:scale);
      fixtures.mock(code:language,count:20,hardware:hardware);
      final semantics=tester.ensureSemantics();
      try{
        app.main();await tester.pumpAndSettle();
        final control=find.byKey(const ValueKey('android-home-frame-chooser'));
        await tester.ensureVisible(control);await tester.pumpAndSettle();
        expect(control.hitTestable(),findsOneWidget);
        expect(tester.getSize(control).height,greaterThanOrEqualTo(48));
        expect(tester.getSize(control).width,greaterThanOrEqualTo(48));
        expect(find.descendant(of:control,matching:find.text(app.tr(name))),findsOneWidget);
        expect(find.descendant(of:control,matching:find.byTooltip(app.tr('Choose your frame'))),findsOneWidget);
        final node=tester.getSemantics(control),data=node.getSemanticsData();
        final label='${app.tr('Choose your frame')}: ${app.tr(name)}';
        expect(data.label,label);
        expect(find.bySemanticsLabel(label),findsOneWidget);
        expect(data.hasFlag(SemanticsFlag.isButton),isTrue);
        expect(data.hasFlag(SemanticsFlag.isEnabled),isTrue);
        expect(data.hasAction(SemanticsAction.tap),isTrue);
        tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id,SemanticsAction.tap);
        await tester.pumpAndSettle();
        expect(find.text(app.tr('Frame hardware')),findsOneWidget);
        final selected=find.byWidgetPredicate((w)=>w is RadioListTile<String>&&w.value==hardware);
        // At enlarged text Other lies below the lazy chooser viewport.
        if(selected.evaluate().isEmpty)await tester.scrollUntilVisible(selected,120,
          scrollable:find.byType(Scrollable).first);
        await tester.ensureVisible(selected);await tester.pumpAndSettle();
        expect(selected.hitTestable(),findsOneWidget);
        expect(tester.widget<RadioListTile<String>>(selected).groupValue,hardware);
        await tester.binding.handlePopRoute();await tester.pumpAndSettle();
        expect(control,findsOneWidget);
        expect(tester.getSemantics(control).getSemanticsData().label,label);
        expect(fixtures.calls.where((call)=>['setHardware','pick','openProject','render','draft','saveProject'].contains(call.method)),isEmpty);
        expect(tester.takeException(),isNull);
      }finally{semantics.dispose();}
    },variant:TargetPlatformVariant.only(TargetPlatform.android));
  }
}
