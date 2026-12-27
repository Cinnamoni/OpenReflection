// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,large,power) in [(false,false,false),(true,false,false),(false,true,false),(false,false,true)]){
    testWidgets('Option sheet selection uses one continuous highlight (reduced=$reduced,large=$large,power=$power)',(tester)async{
      tester.view.physicalSize=large?const Size(320,780):const Size(390,844);
      tester.view.devicePixelRatio=1;
      tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng();
      int renders=0,drafts=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,
            if(power)'renderBudget':'Power saving'};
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
      Future<void> tap(Finder finder)async{
        if(finder.hitTestable().evaluate().isEmpty)await tester.ensureVisible(finder.last);
        await tester.pumpAndSettle();
        expect(finder.hitTestable(),findsOneWidget);
        await tester.tap(finder.hitTestable());await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text('Looks'));
      await tap(find.byTooltip('Looks options'));
      final profile=find.byKey(const ValueKey('option-tab-Looks'));
      final color=find.byKey(const ValueKey('option-tab-Color'));
      final dither=find.byKey(const ValueKey('option-tab-Dither'));
      final highlight=find.byKey(const ValueKey('option-tab-highlight'));
      expect(highlight,findsOneWidget);
      final starting=tester.getRect(highlight);
      final expectedColor=tester.getRect(color);
      expect(starting.left,closeTo(tester.getRect(profile).left,.1));
      expect(tester.getSize(profile).height,tester.getSize(color).height);
      expect(tester.getSize(color).height,tester.getSize(dither).height);
      final beforeRenders=renders,beforeDrafts=drafts;
      await tester.tap(color);await tester.pump();
      expect(find.byKey(const ValueKey('option-panel-Color')),findsOneWidget);
      expect(find.byKey(const ValueKey('option-panel-Looks')),findsNothing);
      expect(find.ancestor(of:color,matching:find.byType(Semantics)).evaluate()
        .any((e)=>(e.widget as Semantics).properties.selected==true),isTrue);
      if(reduced||power)expect(tester.getRect(highlight).left,closeTo(expectedColor.left,.1));
      else{
        expect(tester.getRect(highlight).left,closeTo(starting.left,.1));
        await tester.pump();await tester.pump(const Duration(milliseconds:50));
        final mid=tester.getRect(highlight).left;
        expect(mid,inExclusiveRange(starting.left,expectedColor.left));
        // A second selection in mid-flight must continue from the current
        // highlight rather than resetting or leaving two selected pills.
        await tester.tap(dither);await tester.pump();
        expect(tester.getRect(highlight).left,closeTo(mid,.1));
        expect(find.byKey(const ValueKey('option-panel-Dither')),findsOneWidget);
        expect(find.byKey(const ValueKey('option-panel-Color')),findsNothing);
      }
      await tester.pumpAndSettle();
      final selected=reduced||power?color:dither;
      expect(tester.getRect(highlight).left,closeTo(tester.getRect(selected).left,.1));
      expect(highlight,findsOneWidget);
      expect(renders,beforeRenders);expect(drafts,beforeDrafts);
      final done=find.byKey(const ValueKey('option-done'));
      if(done.evaluate().isEmpty){
        final panel=find.byKey(ValueKey('option-panel-${reduced||power?"Color":"Dither"}'));
        await tester.scrollUntilVisible(done,300,scrollable:find.descendant(of:panel,
          matching:find.byType(Scrollable)).first);
      }
      await tap(done);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
