// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;


void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final reduced in [false,true]){
    for(final large in [false,true]){
    testWidgets('Auto result cards have aligned heights and keep an already visible selection still (reduced=$reduced,large=$large)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAMAAAAECAIAAADETxJQAAAAF0lEQVR4nGMMKF/MwMDAwMDAxAAD2FgANjEBci055h0AAAAASUVORK5CYII=');
      final original=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAMAAAAECAIAAADETxJQAAAAF0lEQVR4nGN8HyDEwMDAwMDAxAAD2FgAM6sBWS/iMJoAAAAASUVORK5CYII=');
      int smartCalls=0,scoreCalls=0,renders=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',
            for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],
            'defaultColor':0,'Color':['Off','Skipper','Cel Colour'],
            'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
              'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis',
              'Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'autoIdentity':'palette-a','derivativeBaseIdentity':'base-a','projectTags':'{}','languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','learnAuto':false};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':return png;
          case 'optionPreview':return call.arguments['originalCrop']==true?original:png;
          case 'inkProof':
            if(call.arguments['proofSlot']!=null)return {'texture':call.arguments['proofSlot']=='a'?91:92};
            return png;
          case 'draft':return {'texture':300};
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
          case 'saveProject':return true;
          case 'smartImage':
            smartCalls++;return [for(final title in ['Contours','Softer tones','Crisper detail'])
              {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
          case 'scorePreviewBatch':return null;
          case 'scorePreview':
            final m=call.arguments as Map;
            if(m['autoMetrics']!=true)return 65.0;
            scoreCalls++;
            if(m['autoNative']==true)return <num>[0,0,0,0,80];
            final best=m['Profile']==1&&m['Brightness']==8;
            const detail=.5;
            return <num>[best?98:60,.5,100,detail,detail,detail,detail,detail,detail];
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
        await tester.pumpAndSettle();expect(f.hitTestable(),findsWidgets);
        await tester.tap(f.hitTestable().last);await tester.pumpAndSettle();
      }
      await tap(find.text('Choose photo'));
      final auto=find.widgetWithText(TextButton,'Auto');
      await tap(auto);await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      expect(find.text('Auto suggestions'),findsOneWidget);
      final cards=find.byWidgetPredicate((w)=>w is Material&&w.shape is RoundedRectangleBorder&&
        (w.shape as RoundedRectangleBorder).borderRadius==BorderRadius.circular(14));
      expect(cards.evaluate().length,greaterThanOrEqualTo(3));
      final first=cards.at(0),second=cards.at(1),third=cards.at(2);
      final strip=find.ancestor(of:first,matching:find.byWidgetPredicate((w)=>
        w is SingleChildScrollView&&w.scrollDirection==Axis.horizontal)).first;
      await tester.ensureVisible(first);await tester.pumpAndSettle();
      final firstRect=tester.getRect(first),next=tester.getRect(second);
      expect(next.right,lessThanOrEqualTo(tester.getRect(strip).right));
      final before=Map.of(last),beforeRenders=renders,scored=scoreCalls,smart=smartCalls;
      // Selecting another entirely visible result should not rearrange
      // the thumbnails under the viewer or take the previous one away.
      Finder scoreFor(Finder card)=>find.descendant(of:card,matching:find.byWidgetPredicate((w)=>
        w is Text&&RegExp(r'^\d+\.\d/100$').hasMatch(w.data??'')));
      final score=scoreFor(second);
      expect(score.hitTestable(),findsOneWidget);
      await tester.tap(score);await tester.pumpAndSettle();
      expect(tester.getRect(first).left,closeTo(firstRect.left,.1));
      expect(tester.getRect(second).left,closeTo(next.left,.1));
      // Optional Apply shortcuts and status labels must not produce a
      // jagged filmstrip, at normal or enlarged text sizes.
      final heights=[for(int i=0;i<cards.evaluate().length;i++)tester.getSize(cards.at(i)).height];
      expect(heights.every((height)=>(height-heights.first).abs()<.1),isTrue,reason:'Cards use one aligned surface');
      expect(tester.getCenter(scoreFor(first)).dy,closeTo(tester.getCenter(score).dy,.1));
      expect(find.ancestor(of:score,matching:find.byType(Semantics)).evaluate()
        .any((e)=>(e.widget as Semantics).properties.selected==true),isTrue);
      final outside=tester.getRect(third);
      expect(outside.right,greaterThan(tester.getRect(strip).right));
      final thirdScore=scoreFor(third);
      expect(thirdScore.hitTestable(),findsOneWidget);
      await tester.tap(thirdScore);await tester.pump();
      if(!reduced){
        expect(tester.getRect(third).left,closeTo(outside.left,.1));
        await tester.pump();await tester.pump(const Duration(milliseconds:55));
        expect(tester.getRect(third).left,lessThan(outside.left));
      }
      await tester.pumpAndSettle();
      expect(tester.getRect(third).right,lessThanOrEqualTo(tester.getRect(strip).right+.1));
      expect(find.ancestor(of:thirdScore,matching:find.byType(Semantics)).evaluate()
        .any((e)=>(e.widget as Semantics).properties.selected==true),isTrue);
      expect(last,before);expect(renders,beforeRenders);expect(scoreCalls,scored);expect(smartCalls,smart);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
    }
  }
}
