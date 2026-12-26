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
  for(final accepted in [false,true]){
    testWidgets('Auto selection learning acknowledges weights before another scoring operation ($accepted)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng(),learn=Completer<bool>();
      int smartCalls=0,learningWrites=0,scoreCalls=0;
      List<double>? weights;
      final recipeIds=<String,int>{};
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
          case 'settings':return {'presets':'{}','hardware':'skipper','learnAuto':true,'autoBias':List.filled(6,0.0)};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'optionPreview':return png;
          case 'inkProof':
            if(call.arguments['proofSlot']!=null)return {'texture':call.arguments['proofSlot']=='a'?91:92};
            return png;
          case 'draft':return {'texture':300};
          case 'render':return {'texture':1200,'thumb':png};
          case 'saveProject':return true;
          case 'learnAuto':
            learningWrites++;weights=(call.arguments['weights'] as List).cast<num>().map((v)=>v.toDouble()).toList();
            return learn.future;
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
            final keys=m.keys.where((k)=>m[k] is num&&k!='previewWidth').cast<String>().toList()..sort();
            final key=jsonEncode({for(final k in keys)k:m[k]});
            final id=recipeIds.putIfAbsent(key,()=>recipeIds.length+1);
            final detail=id/(id+1);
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
      final oldAuto=tester.widget<TextButton>(auto).onPressed!;
      await tap(auto);await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      expect(find.text('Auto suggestions'),findsOneWidget);
      await tap(find.text('Compare any two'));
      await tap(find.text('Use B'));
      expect(learningWrites,1);
      expect(weights!.any((v)=>v!=0),isTrue,reason:'An actual different learned preference is pending');
      final before=smartCalls,scored=scoreCalls;
      final compare=find.widgetWithText(TextButton,'Compare').hitTestable();
      expect(compare,findsOneWidget);
      await tester.tap(compare,warnIfMissed:false);await tester.pumpAndSettle();
      expect(find.text('Auto suggestions'),findsNothing,reason:'Do not open refinement while its learning weights are unresolved');
      await tester.tap(auto,warnIfMissed:false);await tester.pump();
      oldAuto();await tester.pump();
      expect(smartCalls,before,reason:'New Auto runs must use acknowledged learning preferences');
      expect(scoreCalls,scored);
      await tap(find.byTooltip('Tools'));
      expect(tester.widget<ListTile>(find.widgetWithText(ListTile,'Auto preferences')).enabled,isFalse);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Home')).onPressed,isNotNull);
      learn.complete(accepted);await tester.pumpAndSettle();
      expect(tester.widget<TextButton>(auto).onPressed,isNotNull);
      await tap(compare);
      expect(find.text('Auto suggestions'),findsOneWidget);
      expect(find.text('Refresh scores'),accepted?findsOneWidget:findsNothing);
      if(accepted){
        final prior=scoreCalls;
        await tap(find.text('Refresh scores'));
        expect(scoreCalls,greaterThan(prior));
        expect(find.text('Refresh scores'),findsNothing,
          reason:'The recomputed ranking uses a single acknowledged preference set');
      }
      expect(learningWrites,1);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
