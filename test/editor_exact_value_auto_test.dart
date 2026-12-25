// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'support/focused_auto.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  for(final action in ['restore','unchanged','cancel']){
    testWidgets('Exact brightness $action after Auto unlocks numeric entry',(tester)async{
      tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      final gate=Completer<List<num>>();
      int held=0,renders=0;
      Map last={};
      Map texture()=>{'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {
            'Profile':['Default','Anime','Manga','Standard','People','Nature',for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],
            'defaultColor':0,'Color':['Off','Skipper','Cel Colour'],
            'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
              'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis',
              'Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000];
          case 'optionPreview':case 'snapshot':return png;
          case 'draft':return texture();
          case 'render':renders++;last=Map.of(call.arguments as Map);return texture();
          case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail'])
            {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
          case 'scorePreviewBatch':return null;
          case 'scorePreview':
            final m=call.arguments as Map;
            if(m['autoMetrics']!=true)return 65.0;
            if(held==0){held++;return gate.future;}
            if(m['autoNative']==true)return <num>[0,0,0,0];
            return <num>[m['Profile']==1&&m['Brightness']==8?98:60,.5,100];
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.text('Choose photo'));await tester.pumpAndSettle();
      expect(last['Brightness'],0);
      final adjust=find.text('Adjust').last;
      await tester.ensureVisible(adjust);await tester.pumpAndSettle();
      await tester.tap(adjust);await tester.pumpAndSettle();
      expect(find.byTooltip('Brightness · Enter value'),findsOneWidget);
      await tester.tap(find.text('Auto'));await tester.pump();
      await tester.pump(const Duration(milliseconds:50));
      expect(held,1);
      expectAutoFocused(tester);
      expect(find.byType(TextFormField),findsNothing);
      gate.complete(<num>[60,.5,100]);await closeAutoSuggestions(tester);
      expect(last['Profile'],1);expect(last['Brightness'],8);
      final winner=Map.of(last),count=renders;
      // Explicit values remain precise after the winning recipe is applied.
      final value=find.byTooltip('Brightness · Enter value');
      await tester.ensureVisible(value);await tester.pump(const Duration(milliseconds:100));
      expect(value.hitTestable(),findsOneWidget);
      await tester.tap(value);await tester.pump();
      await tester.pump(const Duration(milliseconds:450));
      expect(find.byType(TextFormField),findsOneWidget);
      await tester.enterText(find.byType(TextFormField),'0');
      if(action=='unchanged')await tester.enterText(find.byType(TextFormField),'8');
      if(action=='cancel'){
        await tester.tap(find.widgetWithText(TextButton,'Cancel'));
      }else{
        await tester.tap(find.widgetWithText(FilledButton,'Apply'));
      }
      await tester.pumpAndSettle();
      if(action=='restore'){
        expect(last['Brightness'],0,reason:'Apply must use the explicit value even if it equals the pre-Auto value');
        expect(renders,count+1);
        for(final e in winner.entries){
          if(e.key!='Brightness')expect(last[e.key],e.value,reason:'Keep other Auto setting ${e.key}');
        }
      }else{
        expect(last,winner);expect(renders,count);
      }
      expect(find.byType(TextFormField),findsNothing);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
