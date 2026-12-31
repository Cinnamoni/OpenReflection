// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show SemanticsAction,SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (language,viewport,scale) in [
    ('en',const Size(1440,960),1.0),
    ('ar',const Size(1120,700),2.0),
  ])testWidgets('Windows Home creation cards announce button roles and retain keyboard actions ($language)',(tester)async{
    f.size(tester,viewport,scale:scale);
    f.mock(code:language,animationMode:'Off',photoPickFailure:'cancel');
    final semantics=tester.ensureSemantics();
    try{
      app.main();await tester.pumpAndSettle();
      final photo=find.byKey(const ValueKey('home-choose-photo'));
      final collage=find.byKey(const ValueKey('home-create-collage'));
      for(final (action,label,detail) in [
        (photo,'Choose photo','Single photo'),
        (collage,'Create collage','2–12 photos'),
      ]){
        await tester.ensureVisible(action);await tester.pumpAndSettle();
        final node=tester.getSemantics(action),data=node.getSemanticsData();
        debugPrint('Windows creation $label: $data');
        expect(data.hasFlag(SemanticsFlag.isButton),isTrue,reason:'Creation card must announce its button role');
        expect(data.hasFlag(SemanticsFlag.isEnabled),isTrue);
        expect(data.hasAction(SemanticsAction.tap),isTrue);
        expect(data.label,contains(app.tr(label)));
        expect('${data.label} ${data.hint}',contains(app.tr(detail)));
        expect(action.hitTestable(),findsOneWidget);
      }
      final tooltip=find.ancestor(of:photo,matching:find.byType(Tooltip));
      expect(tooltip,findsOneWidget);
      expect(tester.widget<Tooltip>(tooltip).message,contains('Ctrl+O'));
      final label=find.descendant(of:photo,matching:find.text(app.tr('Choose photo')));
      final focus=Focus.of(tester.element(label));
      focus.requestFocus();await tester.pump();
      expect(focus.hasPrimaryFocus,isTrue);
      expect(tester.getSemantics(photo).getSemanticsData().hasFlag(SemanticsFlag.isFocused),isTrue);
      f.calls.clear();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
      expect(f.calls.where((c)=>c.method=='pick'),hasLength(1));
      final node=tester.getSemantics(collage);
      tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id,SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(find.byType(app.LayoutEditor),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(find.byType(app.LayoutEditor),findsNothing);
      expect(f.calls.where((c)=>['render','draft','saveProject','openProject','removeProject'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }finally{semantics.dispose();}
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}
