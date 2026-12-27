// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (compact,firstOverlay,power) in [(false,true,false),(false,false,false),(true,true,false),(true,false,false),(false,true,true)]){
    testWidgets('Shadow inspection retains the zoomed area during diagnostic changes (compact=$compact,overlayFirst=$firstOverlay,power=$power)',(tester)async{
      tester.view.physicalSize=compact?const Size(320,780):const Size(390,844);
      tester.view.devicePixelRatio=1;
      tester.platformDispatcher.textScaleFactorTestValue=compact?2:1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:compact);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng(),pending=Completer<Object?>();
      final recipes=<Map>[];
      final saved=jsonEncode({'edit':{...app.editorDefaults(1),'Dither':1},'past':[],'future':[]});
      int renders=0,saves=0,releases=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','advanced':true,
            'Profile':['Default','Anime','Manga','People'],'defaultColor':1,
            'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive','Adaptive ordered','No Dithering'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'appearance':compact?'Light':'Dark',if(power)'renderBudget':'Power saving'};
          case 'projects':return [['a',1700000000000,png]];
          case 'openProject':return saved;
          case 'source':return [77,800,1000,1];
          case 'optionPreview':case 'snapshot':return png;
          case 'shadowProof':
            recipes.add(Map.of(call.arguments as Map));
            if(recipes.length==2)return pending.future;
            return {'texture':93};
          case 'render':renders++;return {'texture':1200,'thumb':png};
          case 'draft':return {'texture':300};
          case 'saveProject':saves++;return true;
          case 'closeProofTextures':releases++;return true;
          case 'smartImage':return [];
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      final resume=find.byKey(const ValueKey('home-continue-project'));
      if(resume.evaluate().isEmpty)await tester.scrollUntilVisible(resume,150,scrollable:find.byType(Scrollable).first);
      await tap(resume);await tap(find.byTooltip('Tools'));
      final tool=find.text('Shadow inspection');
      if(tool.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(tool,150,scrollable:find.byType(Scrollable).last);
      await tap(tool);
      final viewer=find.byType(InteractiveViewer);
      final proof=find.descendant(of:viewer,matching:find.byType(Texture));
      final switcher=find.widgetWithText(SwitchListTile,'Show diagnostic overlay');
      final endpoints=find.widgetWithText(CheckboxListTile,'Mark black/white endpoints');
      expect(recipes,hasLength(1));
      final done=find.widgetWithText(FilledButton,'Done');
      expect(done.hitTestable(),findsOneWidget);
      final doneBounds=tester.getRect(done);
      final beforeRender=renders,beforeSave=saves;
      final marker=find.byKey(ValueKey(firstOverlay?'shadow-legend-Shadow fallback':'shadow-legend-Black/white endpoints'));
      Color markerColour()=> (tester.widget<DecoratedBox>(find.descendant(of:marker,
        matching:find.byType(DecoratedBox))).decoration as BoxDecoration).color!;
      final initialColour=firstOverlay?const Color(0xff3286ff):Colors.transparent;
      final finalColour=firstOverlay?Colors.transparent:const Color(0xffef4444);
      expect(markerColour(),initialColour);
      final fitted=tester.getRect(proof),viewport=tester.getRect(viewer);
      final c=viewport.center;
      final a=await tester.startGesture(c-const Offset(20,0),pointer:1);
      final b=await tester.startGesture(c+const Offset(20,0),pointer:2);
      await a.moveTo(c-const Offset(70,0));await b.moveTo(c+const Offset(70,0));
      await tester.pump();await a.up();await b.up();await tester.pumpAndSettle();
      expect(tester.getRect(proof).width,greaterThan(fitted.width*1.4));
      final beforePan=tester.getRect(proof);
      await tester.dragFrom(c,const Offset(35,25));await tester.pumpAndSettle();
      expect(tester.getRect(proof).topLeft,isNot(beforePan.topLeft));
      final inspected=tester.getRect(proof);
      Future<void> makeVisible(Finder control)async{
        if(control.evaluate().isEmpty)await tester.scrollUntilVisible(control,100,scrollable:find.byType(Scrollable).last);
        await tester.ensureVisible(control);await tester.pumpAndSettle();
      }
      Future<void> checkStable(String phase)async{
        print('SHADOW compact=$compact overlayFirst=$firstOverlay $phase fitted=$viewport actual=${tester.getRect(viewer)} zoomed=$inspected actualZoom=${tester.getRect(proof)}');
        expect(tester.getRect(viewer),viewport,reason:'$phase must not move the fitted proof');
        expect(tester.getRect(proof),inspected,reason:'$phase must retain the inspected area');
        expect(tester.getRect(done),doneBounds,reason:'Done remains visibly anchored');
        expect(done.hitTestable(),findsOneWidget);
      }
      final first=firstOverlay?switcher:endpoints;
      await makeVisible(first);
      await tester.tap(first);await tester.pump();
      final startColour=markerColour();
      await tester.pump();await tester.pump(const Duration(milliseconds:55));
      final middleColour=markerColour();
      if(compact||power){
        expect(startColour,finalColour);expect(middleColour,finalColour);
      }else{
        expect(startColour,initialColour);
        expect(middleColour.alpha,inExclusiveRange(0,255));
      }
      expect(recipes,hasLength(2));
      expect(find.byType(LinearProgressIndicator),findsOneWidget);
      expect(recipes.last['shadowOverlay'],!firstOverlay);
      expect(recipes.last['shadowEndpoints'],!firstOverlay);
      await checkStable('pending');
      pending.complete({'texture':93});await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator),findsNothing);
      await checkStable('resolved');
      expect(markerColour(),finalColour);
      if(firstOverlay){
        final box=tester.widget<CheckboxListTile>(endpoints);
        expect(box.onChanged,isNull);
        await makeVisible(endpoints);
        await tester.tap(endpoints,warnIfMissed:false);await tester.pumpAndSettle();
        expect(recipes,hasLength(2),reason:'A hidden overlay cannot request endpoint markings');
      }
      await makeVisible(switcher);
      await tap(switcher);
      expect(recipes.last['shadowOverlay'],firstOverlay);
      await checkStable('overlay toggled back');
      if(!firstOverlay){
        await makeVisible(switcher);await tap(switcher);
        await checkStable('overlay reenabled');
      }
      await makeVisible(endpoints);await tap(endpoints);
      await checkStable('endpoints toggled');
      expect(recipes.last['shadowEndpoints'],firstOverlay);
      expect(recipes.every((r)=>r['Shadow cutoff']==64&&r['proofSession']==recipes.first['proofSession']&&r['proofSlot']=='audition'),isTrue);
      expect(renders,beforeRender);expect(saves,beforeSave);
      await tap(done);
      expect(find.widgetWithText(AppBar,'Shadow inspection'),findsNothing);
      expect(releases,1);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
