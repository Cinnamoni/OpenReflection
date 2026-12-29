// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  for(final (desktop,corrupt) in [(false,false),(true,true)])testWidgets('Auto suggestions retry the failed preview in place ($desktop,$corrupt)',(tester)async{
    if(desktop)debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=desktop?const Size(980,680):const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    bool failTile=true,failReference=true;
    int tileRequests=0,referenceRequests=0,renders=0,scores=0;
    final requests=<Map>[];
    Uint8List bad()=>corrupt?Uint8List.fromList([1,2,3,4,5]):Uint8List(0);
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
            if(call.arguments['originalCrop']==true){
              referenceRequests++;
              if(failReference){failReference=false;return bad();}
              return png;
            }
            requests.add(Map.of(call.arguments as Map));tileRequests++;
            if(failTile){failTile=false;return bad();}
          }
          return png;
        case 'inkProof':return png;
        case 'saveProject':return true;
        case 'render':
          renders++;last=Map.of(call.arguments as Map);
          return {'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
        case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail'])
          {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
        case 'scorePreviewBatch':return null;
        case 'scorePreview':
          final m=call.arguments as Map;
          if(m['autoMetrics']!=true)return 65.0;
          scores++;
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
    await tap('Choose photo');await tap('Auto');
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    final winner=Map.of(last),count=renders,scoreCount=scores;
    expect(find.text('Auto suggestions'),findsOneWidget);
    expect(tileRequests,greaterThan(1));
    final firstRequests=tileRequests,failed=Map.of(requests.first);
    // The failed candidate should be recoverable in the same sheet, with
    // the other scored alternatives and editor recipe unchanged.
    final card=find.byKey(const ValueKey('auto-result-card-0'));
    final retry=find.descendant(of:card,matching:find.byTooltip('Retry preview'));
    await tester.ensureVisible(card);await tester.pumpAndSettle();
    expect(retry,findsOneWidget);
    await tester.tap(retry);await tester.pumpAndSettle();
    expect(tileRequests,firstRequests+1);expect(requests.last,failed);expect(retry,findsNothing);
    expect(find.text('Auto suggestions'),findsOneWidget);
    // A failed original reference is also retryable without closing Auto.
    await tap('Previous edit ▾');await tap('Original');
    final hold=find.text('Hold to compare');
    Future<void> holdPreview()async{
      final gesture=await tester.startGesture(tester.getCenter(hold));
      await tester.pump();await tester.pump(const Duration(milliseconds:100));
      await gesture.up();await tester.pumpAndSettle();
    }
    await holdPreview();expect(referenceRequests,1);
    await holdPreview();expect(referenceRequests,2);
    await holdPreview();expect(referenceRequests,2,reason:'A warm reference must not render again');
    expect(last,winner);expect(renders,count);expect(scores,scoreCount);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
