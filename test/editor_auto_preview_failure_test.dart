// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  testWidgets('Auto suggestions and comparison safely retry an empty native proof',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    bool failTile=true,failPair=true;
    int tileRequests=0,pairRequests=0,renders=0;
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
        case 'optionPreview':
          if(call.arguments['previewPriority']=='tile'){
            tileRequests++;
            if(failTile){failTile=false;return Uint8List(0);}
          }
          return png;
        case 'inkProof':
          if(call.arguments['proofSlot']!=null){
            pairRequests++;
            if(failPair){failPair=false;return Uint8List(0);}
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
          return <num>[m['Profile']==1&&m['Brightness']==8?98:60,.5,100];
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
    Future<void> back()async{await tester.binding.handlePopRoute();await tester.pumpAndSettle();}
    await tap('Choose photo');await tap('Auto');
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    final winner=Map.of(last),count=renders;
    expect(find.text('Auto suggestions'),findsOneWidget);
    expect(find.text('Auto suggestions'),findsOneWidget);
    expect(tileRequests,greaterThan(1));
    expect(find.byIcon(Icons.broken_image_outlined),findsOneWidget,reason:'Empty PNG is a failed card, not an image');
    expect(tester.takeException(),isNull);
    final firstRequests=tileRequests;
    await back();await tap('Compare');
    expect(tileRequests,greaterThan(firstRequests));expect(find.byIcon(Icons.broken_image_outlined),findsNothing);
    await tap('Compare any two');
    expect(pairRequests,2);
    expect(find.text('Retry preview'),findsOneWidget,reason:'A failed pair proof must offer retry rather than Use A/B');
    expect(find.text('Use A'),findsNothing);expect(find.text('Use B'),findsNothing);
    expect(last,winner);expect(renders,count);
    await tap('Retry preview');
    expect(pairRequests,4);
    expect(find.byWidgetPredicate((w)=>w is Texture&&w.textureId==91),findsOneWidget);
    expect(find.byWidgetPredicate((w)=>w is Texture&&w.textureId==92),findsOneWidget);
    expect(find.text('Use A'),findsOneWidget);expect(find.text('Use B'),findsOneWidget);
    await back();await back();
    expect(last,winner);expect(renders,count);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
