// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show SemanticsAction,SemanticsFlag,PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixture=HomeRefinementFixture();
  for(final (language,viewport,scale,ratio,via) in [
    ('en',const Size(1440,960),1.0,1.25,'keyboard'),
    ('ar',const Size(1120,700),2.0,2.0,'semantic'),
    ('en',const Size(980,600),1.0,1.0,'mouse'),
  ]){
    for(final (key,label,detail) in [
      ('windows-home-drop','Drop photos here','Click to browse or drag photos from File Explorer.'),
      ('home-library-heading-action','Library',''),
    ])testWidgets('Windows Home $label is an actionable button ($language/$via)',(tester)async{
      fixture.size(tester,viewport,scale:scale);
      tester.view.physicalSize=viewport*ratio;
      tester.view.devicePixelRatio=ratio;
      fixture.mock(code:language,recent:false,animationMode:'Off',photoPickFailure:'cancel',
        libraryIndex:'{"tags":{},"trash":[],"photos":[]}');
      final semantics=tester.ensureSemantics();
      try{
        app.main();await tester.pumpAndSettle();
        final action=find.byKey(ValueKey(key));
        final text=find.descendant(of:action,matching:find.text(app.tr(label)));
        await tester.ensureVisible(action);await tester.pumpAndSettle();
        expect(action.hitTestable(),findsOneWidget);
        final box=tester.getRect(action);
        expect(box.width,greaterThanOrEqualTo(38));
        expect(box.height,greaterThanOrEqualTo(38));
        final node=tester.getSemantics(action),data=node.getSemanticsData();
        debugPrint('Home $key: $data');
        expect(data.hasAction(SemanticsAction.tap),isTrue);
        expect(data.hasFlag(SemanticsFlag.isButton),isTrue,
          reason:'Action must announce its button role, not only a clickable text');
        expect(data.hasFlag(SemanticsFlag.isEnabled),isTrue);
        expect(data.label,contains(app.tr(label)));
        if(detail.isNotEmpty)expect('${data.label} ${data.hint}',contains(app.tr(detail)));
        if(key=='home-library-heading-action'){
          final hint='${app.tr('Manage library')} (Ctrl+L)';
          // Preserve the current action's tooltip in the same exported node.
          expect(data.tooltip,hint);
          final tooltip=find.ancestor(of:action,matching:find.byTooltip(hint));
          expect(tooltip,findsOneWidget);
        }
        fixture.calls.clear();
        if(via=='semantic'){
          tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id,SemanticsAction.tap);
        }else if(via=='keyboard'){
          final focus=Focus.of(tester.element(text));
          focus.requestFocus();await tester.pumpAndSettle();
          expect(focus.hasPrimaryFocus,isTrue);
          expect(tester.getSemantics(action).getSemanticsData().hasFlag(SemanticsFlag.isFocused),isTrue);
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        }else{
          final gesture=await tester.startGesture(box.center,kind:PointerDeviceKind.mouse);
          await gesture.up();
        }
        await tester.pumpAndSettle();
        if(key=='windows-home-drop'){
          expect(fixture.calls.where((c)=>c.method=='pick'),hasLength(1));
          expect(action,findsOneWidget);
          expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
        }else{
          expect(find.byKey(const ValueKey('windows-library-navigation')),findsOneWidget);
          expect(fixture.calls.where((c)=>c.method=='libraryIndex'),isNotEmpty);
          expect(fixture.calls.where((c)=>c.method=='pick'),isEmpty);
          await tester.binding.handlePopRoute();await tester.pumpAndSettle();
          expect(action,findsOneWidget);
        }
        expect(fixture.calls.where((c)=>['openProject','saveProject','render','draft','libraryEdit','setHardware'].contains(c.method)),isEmpty);
        expect(tester.takeException(),isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }finally{semantics.dispose();}
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
