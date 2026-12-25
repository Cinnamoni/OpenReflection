// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show SemanticsAction;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Full-screen preview excludes hidden buttons from focus and can restore controls accessibly',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics=tester.ensureSemantics();
    try{
      final png=onePixelPng();
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      Map last={};
      int renders=0;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'draft':return {'texture':22};
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
          case 'saveProject':return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
      final before=Map.of(last),count=renders;
      await tester.tap(find.byTooltip('Full screen'));await tester.pumpAndSettle();
      final viewer=find.byType(InteractiveViewer);
      final close=find.byIcon(Icons.close_outlined),reset=find.byIcon(Icons.fit_screen_outlined);
      expect(viewer,findsOneWidget);
      Color focusInk(){
        final frame=tester.widget<DecoratedBox>(find.ancestor(of:viewer,matching:find.byWidgetPredicate(
          (w)=>w is DecoratedBox&&w.position==DecorationPosition.foreground)).first);
        return ((frame.decoration as BoxDecoration).border as Border).top.color;
      }
      expect(focusInk(),Colors.transparent);
      final closeFocus=Focus.of(tester.element(close)),resetFocus=Focus.of(tester.element(reset));
      expect(closeFocus.canRequestFocus,isTrue);
      expect(resetFocus.canRequestFocus,isTrue);
      // Touching artwork toggles chrome. Hidden controls must not remain
      // keyboard traversable or be activated by a stale focus selection.
      closeFocus.requestFocus();await tester.pumpAndSettle();
      expect(closeFocus.hasFocus,isTrue);
      await tester.tap(viewer);await tester.pumpAndSettle();
      expect(closeFocus.hasFocus,isFalse);
      expect(closeFocus.canRequestFocus,isFalse);
      expect(resetFocus.canRequestFocus,isFalse);
      final show=find.bySemanticsLabel('Show controls');
      expect(show,findsOneWidget);
      expect(tester.getSemantics(show).getSemanticsData().hasAction(SemanticsAction.tap),isTrue);
      tester.binding.pipelineOwner.semanticsOwner!.performAction(tester.getSemantics(show).id,SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(closeFocus.canRequestFocus,isTrue);
      expect(resetFocus.canRequestFocus,isTrue);
      expect(find.byTooltip('Close').hitTestable(),findsOneWidget);
      final hide=find.bySemanticsLabel('Hide controls');
      expect(hide,findsOneWidget);
      // Keyboard navigation can reach the artwork toggle and activate it.
      final toggle=Focus.of(tester.element(viewer));
      toggle.requestFocus();await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Show controls'),findsOneWidget);
      expect(closeFocus.canRequestFocus,isFalse);
      expect(focusInk(),Colors.white,reason:'Keyboard focus has a visible indicator.');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
      expect(find.byTooltip('Close').hitTestable(),findsOneWidget);
      await tester.tap(find.byTooltip('Reset zoom'));await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));await tester.pumpAndSettle();
      expect(viewer,findsNothing);
      expect(last,before);expect(renders,count);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }finally{semantics.dispose();}
  });
}
