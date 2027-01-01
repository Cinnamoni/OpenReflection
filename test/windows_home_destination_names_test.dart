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
  for(final (language,viewport,scale,hardware,name,title) in [
    ('en',const Size(1440,960),1.0,'skipper','Skipper · 13.3″','Sunflower study'),
    ('ar',const Size(1120,700),2.0,'ringlet','Ringlet · 10″','دراسة عباد الشمس'),
    ('en',const Size(840,700),1.0,'other','Other','Pastel study'),
  ])testWidgets('Windows Home names frame and resume destinations ($language/$viewport)',(tester)async{
    f.size(tester,viewport,scale:scale);
    tester.view.devicePixelRatio=1.25;
    tester.view.physicalSize=viewport*1.25;
    f.mock(code:language,hardware:hardware,animationMode:'Off',
      customTags:{'a':{'name':title}});
    final semantics=tester.ensureSemantics();
    try{
      app.main();await tester.pumpAndSettle();
      final dashboard=find.byKey(const ValueKey('home-dashboard'));
      final frame=find.ancestor(of:find.text(app.tr(name)),
        matching:find.byWidgetPredicate((widget)=>widget is TextButton));
      final resume=find.byKey(const ValueKey('home-continue-project'));
      final frameLabel='${app.tr('Frame hardware')}: ${app.tr(name)}';
      final resumeLabel='${app.tr('Continue editing')}: $title';

      Future<void> reveal(Finder action)async{
        if(action.evaluate().isEmpty)await tester.scrollUntilVisible(action,120,
          scrollable:find.descendant(of:dashboard,matching:find.byType(Scrollable)).first);
        await tester.ensureVisible(action);await tester.pumpAndSettle();
        expect(action.hitTestable(),findsOneWidget);
        expect(tester.getRect(action).width,greaterThanOrEqualTo(38));
        expect(tester.getRect(action).height,greaterThanOrEqualTo(38));
      }
      SemanticsNode actionNode(String label){
        final nodes=<SemanticsNode>[];
        void walk(SemanticsNode node){
          if(node.isMergedIntoParent)return;
          nodes.add(node);
          node.visitChildren((child){walk(child);return true;});
        }
        walk(tester.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!);
        final named=nodes.where((n)=>n.getSemanticsData().label==label).toList();
        expect(named,hasLength(1),reason:'One exposed semantic name for $label');
        final node=named.single,data=node.getSemanticsData();
        expect(data.hasFlag(SemanticsFlag.isButton),isTrue);
        expect(data.hasFlag(SemanticsFlag.isEnabled),isTrue);
        expect(data.hasAction(SemanticsAction.tap),isTrue);
        return node;
      }
      void checkTooltip(Finder action,String label,String visible){
        final tooltip=find.ancestor(of:action,matching:find.byType(Tooltip));
        expect(tooltip,findsOneWidget);
        final hint=tester.widget<Tooltip>(tooltip);
        expect(hint.message,label);
        expect(hint.excludeFromSemantics,isTrue);
        expect(find.descendant(of:action,matching:find.text(visible)),findsOneWidget);
      }
      Future<void> keyboardActivate(Finder action,String visible,String label)async{
        final focus=Focus.of(tester.element(find.descendant(of:action,matching:find.text(visible))));
        focus.requestFocus();await tester.pumpAndSettle();
        expect(focus.hasPrimaryFocus,isTrue);
        expect(actionNode(label).getSemanticsData().hasFlag(SemanticsFlag.isFocused),isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
      }
      void semanticActivate(String label){
        tester.binding.pipelineOwner.semanticsOwner!.performAction(actionNode(label).id,SemanticsAction.tap);
      }

      await reveal(frame);actionNode(frameLabel);
      checkTooltip(frame,frameLabel,app.tr(name));
      if(language=='ar'){
        semanticActivate(frameLabel);await tester.pumpAndSettle();
      }else{
        await keyboardActivate(frame,app.tr(name),frameLabel);
      }
      final picker=find.byKey(const ValueKey('windows-frame-picker'));
      expect(picker,findsOneWidget);
      final choice=find.byKey(ValueKey('windows-frame-$hardware'));
      await tester.ensureVisible(choice);await tester.pumpAndSettle();
      expect(tester.widget<RadioListTile<String>>(choice).groupValue,hardware);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      await reveal(frame);actionNode(frameLabel);
      expect(f.calls.where((call)=>['setHardware','pick','openProject','render','draft','saveProject'].contains(call.method)),isEmpty);

      await reveal(resume);actionNode(resumeLabel);
      checkTooltip(resume,resumeLabel,app.tr('Continue editing'));
      if(language=='ar'){
        await keyboardActivate(resume,app.tr('Continue editing'),resumeLabel);
      }else{
        semanticActivate(resumeLabel);await tester.pumpAndSettle();
      }
      expect(f.calls.where((call)=>call.method=='openProject').map((call)=>call.arguments),['a']);
      expect(dashboard,findsNothing);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }finally{semantics.dispose();}
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}
