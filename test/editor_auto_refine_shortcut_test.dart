// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  testWidgets('Auto card shortcuts cannot apply an old result while refinement is running',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Map? initial;
    final gate=Completer<List<num>>();
    bool refining=false;int held=0;
    int renders=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,
          'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
            'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis','Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'snapshot':return png;
        case 'optionPreview':return png;
        case 'inkProof':
          if(call.arguments['proofSlot']!=null){
            return {'texture':call.arguments['proofSlot']=='a'?91:92};
          }
          return png;
        case 'render':
          renders++;last=Map.of(call.arguments as Map);
          return {'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
        case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail'])
          {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
        case 'scorePreviewBatch':return null;
        case 'scorePreview':
          final m=call.arguments as Map;
          if(m['autoMetrics']!=true)return 65.0;
          if(m['autoNative']==true)return <num>[0,0,0,0];
          if(refining&&held++==0)return gate.future;
          return <num>[initial!=null&&initial!.entries.every((e)=>e.key=='deferThumbnail'||m[e.key]==e.value)?99:60,.5,100];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(String text)async{
      final f=find.text(text);
      if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
      await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap('Choose photo');
    initial=Map.of(last);
    await tap('Auto');
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    expect(find.text('Auto suggestions'),findsOneWidget);
    final shortcut=find.widgetWithText(TextButton,'Best score');
    expect(shortcut,findsOneWidget);
    expect(tester.widget<TextButton>(shortcut).onPressed,isNotNull);
    final winner=Map.of(last);
    final count=renders;
    await tap('Refine ▾');
    refining=true;
    await tester.tap(find.text('Too dark'));await tester.pump();
    await tester.pump(const Duration(milliseconds:350));
    expect(held,1);
    // The normal Apply action already waits for verification. The small
    // Apply shortcut on the old card must honor exactly the same lock.
    await tester.ensureVisible(shortcut);await tester.pump();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Apply')).onPressed,isNull);
    expect(tester.widget<IconButton>(find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Close')).onPressed,isNotNull);
    final enabled=tester.widget<TextButton>(shortcut).onPressed!=null;
    if(enabled){await tester.tap(shortcut);await tester.pump(const Duration(milliseconds:300));}
    gate.complete(<num>[60,.5,100]);
    await tester.pumpAndSettle();
    expect(enabled,isFalse,reason:'Old candidate shortcuts must be disabled during refinement');
    expect(find.text('Auto suggestions'),findsOneWidget);
    expect(find.text('Starting point'),findsOneWidget);
    expect(last,winner);expect(renders,count);
    await tap('Apply');
    expect(last['Brightness'],winner['Brightness']+6);
    expect(find.text('Auto suggestions'),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
