// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;


void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final reduced in [false,true]){
    testWidgets('Auto ranked thumbnail waits for its first painted frame (reduced=$reduced)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.textScaleFactorTestValue=1;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAMAAAAECAIAAADETxJQAAAAF0lEQVR4nGMMKF/MwMDAwMDAxAAD2FgANjEBci055h0AAAAASUVORK5CYII=');
      final original=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAMAAAAECAIAAADETxJQAAAAF0lEQVR4nGN8HyDEwMDAwMDAxAAD2FgAM6sBWS/iMJoAAAAASUVORK5CYII=');
      final gate=Completer<Uint8List?>();
      final red=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC');
      int smartCalls=0,scoreCalls=0,renders=0,tileRequests=0;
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
          case 'optionPreview':
            if(call.arguments['previewPriority']=='tile'){
              tileRequests++;if(tileRequests==2)return gate.future;
            }
            return call.arguments['originalCrop']==true?original:png;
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
      await tester.tap(auto);await tester.pump();
      for(int i=0;i<60&&find.text('Auto suggestions').evaluate().isEmpty;i++){
        await tester.pump(const Duration(milliseconds:150));
      }
      expect(find.text('Auto suggestions'),findsOneWidget);
      await tester.pump(const Duration(milliseconds:400));
      final card=find.byKey(const ValueKey('auto-result-card-1'));
      expect(card,findsOneWidget);
      await tester.ensureVisible(card);await tester.pump(const Duration(milliseconds:350));
      final art=find.descendant(of:card,matching:find.byWidgetPredicate((w)=>w is SizedBox&&w.height==82));
      expect(art,findsOneWidget);
      final box=tester.getRect(art);
      final zoom=find.descendant(of:art,matching:find.byTooltip('Zoom preview'));
      final image=find.descendant(of:art,matching:find.byType(Image));
      Future<Uint8List> capture(Rect rect)async=>(await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final shot=await layer.toImage(rect);
        try{return (await shot.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();}
        finally{shot.dispose();}
      }))!;
      expect(zoom,findsNothing);
      expect(image,findsNothing);
      final pending=await capture(box);
      final requests=tileRequests,renderCount=renders,scored=scoreCalls,smart=smartCalls,before=Map.of(last);
      gate.complete(red);await tester.pump();await tester.pump();
      expect(image,findsOneWidget);
      final decoding=await capture(box);
      int changed=0;for(int i=0;i<pending.length;i++)if(pending[i]!=decoding[i])changed++;
      debugPrint('Auto thumbnail changed $changed channel bytes before decode');
      expect(zoom,findsNothing,reason:'Zoom is useful only after the thumbnail has a painted frame');
      expect(changed,0,reason:'The waiting plate must not flash blank before decode');
      await tester.runAsync(()=>precacheImage(tester.widget<Image>(image).image,tester.element(image)));
      await tester.pumpAndSettle();
      expect(zoom,findsOneWidget);
      final sample=await capture((box.center-const Offset(0,15)) & const Size(1,1));
      expect(sample,[255,0,0,255]);
      expect(tester.getRect(art),box);
      final score=find.descendant(of:card,matching:find.byWidgetPredicate((w)=>w is Text&&RegExp(r'^\d+\.\d/100$').hasMatch(w.data??'')));
      await tester.tap(score);await tester.pump();
      expect(zoom,findsOneWidget,reason:'A warm selected thumbnail must not reload');
      final other=find.descendant(of:find.byKey(const ValueKey('auto-result-card-0')),
        matching:find.byWidgetPredicate((w)=>w is Text&&RegExp(r'^\d+\.\d/100$').hasMatch(w.data??'')));
      await tester.ensureVisible(other);await tester.pumpAndSettle();
      await tester.tap(other);await tester.pump();
      expect(zoom,findsOneWidget,reason:'Switching away must keep decoded artwork warm');
      await tester.ensureVisible(score);await tester.pumpAndSettle();
      await tester.tap(score);await tester.pump();
      expect(zoom,findsOneWidget,reason:'Returning to a warm card has no extra wait');
      await tester.pumpAndSettle();
      expect(tileRequests,requests);expect(renders,renderCount);expect(scoreCalls,scored);expect(smartCalls,smart);expect(last,before);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
