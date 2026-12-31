// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show SemanticsAction,SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsNode;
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
      SemanticsNode actionNode(String label){
        final nodes=<SemanticsNode>[];
        void walk(SemanticsNode n){
          // visitChildren includes implementation nodes merged into their
          // parent. Only count the nodes actually exported to accessibility.
          if(n.isMergedIntoParent)return;
          nodes.add(n);n.visitChildren((child){walk(child);return true;});
        }
        walk(tester.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!);
        final named=nodes.where((n)=>n.getSemanticsData().label.contains(app.tr(label))).toList();
        for(final n in named){
          final data=n.getSemanticsData();
          debugPrint('Windows named $label: id=${n.id} label=${data.label} hint=${data.hint} button=${data.hasFlag(SemanticsFlag.isButton)} tap=${data.hasAction(SemanticsAction.tap)}');
        }
        final actionable=named.where((n)=>n.getSemanticsData().hasAction(SemanticsAction.tap)).toList();
        expect(actionable,hasLength(1),reason:'Exactly one actionable named semantics node for $label');
        return actionable.single;
      }
      final photo=find.byKey(const ValueKey('home-choose-photo'));
      final collage=find.byKey(const ValueKey('home-create-collage'));
      for(final (action,label,detail) in [
        (photo,'Choose photo','Single photo'),
        (collage,'Create collage','2–12 photos'),
      ]){
        await tester.ensureVisible(action);await tester.pumpAndSettle();
        final node=actionNode(label),data=node.getSemanticsData();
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
      focus.requestFocus();await tester.pumpAndSettle();
      expect(focus.hasPrimaryFocus,isTrue);
      expect(actionNode('Choose photo').getSemanticsData().hasFlag(SemanticsFlag.isFocused),isTrue);
      f.calls.clear();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
      expect(f.calls.where((c)=>c.method=='pick'),hasLength(1));
      final node=actionNode('Create collage');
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
