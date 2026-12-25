// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  for(final edited in [true,false]){
    testWidgets('Mixer ${edited?'applies only hue changes':'unchanged Apply is a no-op'} after Auto finishes',
        (tester)async{
      tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      final gate=Completer<List<num>>();
      int held=0,renders=0,samples=0;
      final mixerProofs=<Map>[];
      Map last={};
      Map texture()=>{'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {
            'Profile':['Default','Anime','Manga','Standard','People','Nature',for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],
            'defaultColor':0,'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
              'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis',
              'Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000];
          case 'optionPreview':
            if(call.arguments['previewChannel']=='mixer')mixerProofs.add(Map.of(call.arguments as Map));
            return png;
          case 'snapshot':return png;
          case 'sampleHue':samples++;return 5;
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
      final color=find.text('Color').last;
      await tester.ensureVisible(color);await tester.tap(color);await tester.pumpAndSettle();
      expect(last['Brightness'],0);
      await tester.tap(find.text('Auto'));await tester.pump();await tester.pump(const Duration(milliseconds:50));
      expect(held,1);
      Future<void> tap(Finder finder)async{
        await tester.ensureVisible(finder.last);
        await tester.pump(const Duration(milliseconds:100));
        expect(finder.last.hitTestable(),findsOneWidget);
        await tester.tap(finder.last);await tester.pump();await tester.pump(const Duration(milliseconds:450));
      }
      await tap(find.byTooltip('Color options'));
      final panel=find.byKey(const ValueKey('option-panel-Color'));
      for(final label in ['Advanced colour','Mixer']){
        final target=find.text(label);
        if(target.hitTestable().evaluate().isEmpty){
          await tester.scrollUntilVisible(target,180,scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
        }
        await tap(target);
      }
      expect(find.widgetWithText(AppBar,'Mixer'),findsOneWidget);
      if(edited){
        await tester.drag(find.byType(Slider).first,const Offset(40,0));
        await tester.pump(const Duration(milliseconds:160));
      }
      gate.complete(<num>[60,.5,100]);await tester.pumpAndSettle();
      expect(last['Profile'],1);expect(last['Brightness'],8);
      final winner=Map.of(last),count=renders;
      if(edited){
        final proofCount=mixerProofs.length;
        expect(mixerProofs.last['Brightness'],0);
        final photo=find.byType(Image).last;
        // The real native sampler uses the approved editor crop, which is
        // now Auto's winning recipe, not the old Mixer proof.
        await tester.tap(photo);await tester.pumpAndSettle();
        expect(samples,0,reason:'The old Mixer proof must not sample the new editor crop');
        expect(mixerProofs.length,proofCount+1);
        expect(mixerProofs.last['Profile'],1);
        expect(mixerProofs.last['Brightness'],8);
        expect(mixerProofs.last['mix0'],greaterThan(0));
        expect(find.text('The photo changed. Choose an option again.'),findsOneWidget);
        await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
        await tester.tap(photo);await tester.pumpAndSettle();
        expect(samples,1);
        expect(find.text('Blue'),findsOneWidget);
      }
      await tester.tap(find.text('Apply'));await tester.pumpAndSettle();
      if(edited){
        expect(last['mix0'],greaterThan(0));expect(renders,count+1);
        for(final e in winner.entries){
          if(e.key!='mix0')expect(last[e.key],e.value,reason:'Mixer must preserve Auto setting ${e.key}');
        }
      }else{
        expect(last,winner);expect(renders,count);
      }
      expect(find.widgetWithText(AppBar,'Mixer'),findsNothing);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
