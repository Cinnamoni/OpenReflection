// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final changed in [false,true]){
    testWidgets('Saved Auto scores survive persisted float learning weights (changed=$changed)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng(),learn=Completer<bool>();
      int learningWrites=0;
      List<double> persistedWeights=List.filled(6,0.0);
      String? savedId,savedState;
      Map last={};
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
          case 'settings':return {'presets':'{}','hardware':'skipper','learnAuto':true,'autoBias':persistedWeights};
          case 'projects':return savedId==null?[]:[[savedId,1700000000000,png,100]];
          case 'list':return [];
          case 'libraryIndex':return jsonEncode({'tags':{},'trash':[],'photos':[]});
          case 'openProject':return savedState;
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'optionPreview':return png;
          case 'inkProof':
            if(call.arguments['proofSlot']!=null)return {'texture':call.arguments['proofSlot']=='a'?91:92};
            return png;
          case 'draft':return {'texture':300};
          case 'render':last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
          case 'saveProject':savedId=call.arguments['id'];savedState=call.arguments['state'];return true;
          case 'learnAuto':
            learningWrites++;weights=(call.arguments['weights'] as List).cast<num>().map((v)=>v.toDouble()).toList();
            final ok=await learn.future;
            // Android SharedPreferences.putFloat stores 32-bit weights,
            // and settings returns those exact floats promoted to double.
            if(ok)persistedWeights=List<double>.of(Float32List.fromList(weights!));
            return ok;
          case 'smartImage':
            return [for(final title in ['Contours','Softer tones','Crisper detail'])
              {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
          case 'scorePreviewBatch':return null;
          case 'scorePreview':
            final m=call.arguments as Map;
            if(m['autoMetrics']!=true)return 65.0;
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
      await tap(auto);await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      expect(find.text('Auto suggestions'),findsOneWidget);
      await tap(find.text('Compare any two'));
      await tap(find.text('Use B'));
      expect(learningWrites,1);
      expect(weights!.any((v)=>v!=0),isTrue,reason:'An actual different learned preference is pending');
      learn.complete(true);await tester.pumpAndSettle();
      expect(persistedWeights.any((v)=>v!=0),isTrue);
      final compare=find.widgetWithText(TextButton,'Compare').hitTestable();
      await tap(compare);
      expect(find.text('Refresh scores'),findsOneWidget);
      await tap(find.text('Refresh scores'));
      expect(find.text('Refresh scores'),findsNothing);
      await tap(find.widgetWithText(FilledButton,'Apply'));
      await tap(find.byTooltip('Home'));
      final before=jsonDecode(savedState!)['auto'] as Map;
      expect((before['scores'] as List),isNotEmpty);
      final chosen=Map.of(last);
      if(changed)persistedWeights=List<double>.of(Float32List.fromList([.5,...persistedWeights.skip(1)]));
      // Leaving Library reloads preferences from the native durable store.
      await tap(find.byTooltip('Manage library'));
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      await tap(find.byKey(const ValueKey('home-continue-project')));
      expect(last,chosen);
      await tap(compare);
      expect(find.text('Refresh scores'),changed?findsOneWidget:findsNothing,
        reason:'Identical native learning weights must not invalidate deliberately refreshed scores');
      await tap(find.byTooltip('Close'));await tap(find.byTooltip('Home'));
      final after=jsonDecode(savedState!)['auto'] as Map;
      expect(after['recipes'],before['recipes']);
      expect(after['selected'],before['selected']);
      expect(after['scores'],changed?isEmpty:before['scores']);
      expect(learningWrites,1);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
