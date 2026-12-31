// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,large) in [(false,false),(true,false),(false,true),(true,true)]){
    testWidgets('A partially visible editor section eases fully into view (reduced=$reduced, large=$large)',(tester)async{
      tester.view.physicalSize=large?const Size(390,844):const Size(320,740);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng();
      int renders=0,drafts=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'saveProject':return true;
          case 'snapshot':return png;
          case 'draft':drafts++;return {'texture':300};
          case 'render':renders++;return {'texture':1200,'thumb':png};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
      final panel=find.byKey(const ValueKey('editor-controls-panel'));
      final rail=find.descendant(of:panel,matching:find.byWidgetPredicate((w)=>
        w is SingleChildScrollView&&w.scrollDirection==Axis.horizontal));
      expect(rail,findsOneWidget);
      final visible=tester.getRect(rail);
      final section=find.widgetWithText(TextButton,large?app.tr('Color'):'Dither');
      final adjust=find.widgetWithText(TextButton,'Adjust');
      final button=tester.getRect(section);
      expect(button.left,lessThan(visible.right));
      expect(button.right,greaterThan(visible.right));
      final rendering=renders,drafting=drafts;
      await tester.tapAt(button.intersect(visible).center);await tester.pump();
      expect(find.ancestor(of:section,matching:find.byType(Semantics)).evaluate()
        .any((e)=>(e.widget as Semantics).properties.selected==true),isTrue);
      if(!reduced){
        expect(tester.getRect(section).left,closeTo(button.left,1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds:70));
        expect(tester.getRect(section).left,lessThan(button.left));
        expect(tester.getRect(section).right,greaterThan(visible.right-2));
      }
      await tester.pumpAndSettle();
      expect(tester.getRect(section).right,lessThanOrEqualTo(visible.right+.1));
      // Deliberately browse the other sections without changing selection.
      await tester.drag(rail,const Offset(-520,0));await tester.pumpAndSettle();
      expect(adjust.hitTestable(),findsOneWidget);
      final browsed=tester.getRect(adjust);
      await tester.pump(const Duration(milliseconds:300));
      expect(tester.getRect(adjust),browsed);
      await tester.tap(adjust);await tester.pumpAndSettle();
      expect(tester.getRect(adjust).right,lessThanOrEqualTo(visible.right+.1));
      expect(renders,rendering);expect(drafts,drafting);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
