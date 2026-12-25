import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async { await app.loadLanguagePacks(); });

  for(final action in ['select','inspect','dismiss'])testWidgets(switch(action){
      'inspect'=>'Stale enlarged catalogue preview asks for a fresh choice',
      'dismiss'=>'Dismissing the catalogue only closes tool previews while Auto is active',
      _=>'Catalogue selection applies to the Auto edit completed behind the picker',
    }, (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final gate=Completer<List<num>>();
    int held=0;
    final closeRequests=<Object?>[];
    Map last={};
    Map texture()=>{'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,
            'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
              'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis',
              'Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
        case 'projects':return [];
        case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':return png;
        case 'closeOptions':closeRequests.add(call.arguments);return null;
        case 'snapshot':return png;
        case 'render':last=Map.of(call.arguments as Map);return texture();
        case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail'])
          {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
        case 'scorePreviewBatch':return null; // Exercise the compatible individual scorer.
        case 'scorePreview':
          final m=call.arguments as Map;
          if(m['autoMetrics']!=true)return 65.0;
          if(held==0){held++;return gate.future;}
          if(m['autoNative']==true)return <num>[0,0,0,0];
          return <num>[m['Profile']==1&&m['Brightness']==8?98:60,.5,100];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Choose photo'));await tester.pumpAndSettle();
    final before=Map.of(last);
    expect(before['Profile'],0);
    await tester.tap(find.text('Auto'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:50));
    expect(held,1);
    // Auto is still processing; enter the actual Color table picker via
    // the editor controls rather than calling its state methods directly.
    final colorRail=find.text('Color').last;
    await tester.ensureVisible(colorRail);
    await tester.pump(const Duration(milliseconds:100));
    expect(colorRail.hitTestable(),findsOneWidget);
    await tester.tap(colorRail);
    await tester.pump(const Duration(milliseconds:250));
    final options=find.byTooltip('Color options');
    await tester.ensureVisible(options);
    await tester.pump(const Duration(milliseconds:100));
    expect(options.hitTestable(),findsOneWidget);
    await tester.tap(options);
    await tester.pump();
    await tester.pump(const Duration(milliseconds:450));
    final colorChoice=find.byKey(const ValueKey('option-choice-Color'));
    await tester.ensureVisible(colorChoice);
    await tester.pump(const Duration(milliseconds:100));
    await tester.tap(colorChoice);
    await tester.pump();
    await tester.pump(const Duration(milliseconds:450));
    expect(find.byType(TextField),findsOneWidget);
    if(action=='dismiss'){
      final count=closeRequests.length;
      await tester.binding.handlePopRoute();await tester.pump();
      await tester.pump(const Duration(milliseconds:450));
      expect(find.byType(TextField),findsNothing);
      // Only the temporary preview route closes. The actual native scheduler
      // test verifies that this non-explicit close preserves pending scores.
      expect(closeRequests.length,count+1);
      expect(closeRequests.last,isNull);
      expect(find.byTooltip('Cancel Auto'),findsOneWidget);
      expect(last,before);
      await tester.binding.handlePopRoute();await tester.pump();
      await tester.pump(const Duration(milliseconds:450));
    }
    // Auto wins with a different profile while the picker remains open (or
    // after its dismissal, without losing the held score).
    gate.complete(<num>[60,.5,100]);
    await tester.pumpAndSettle();
    expect(last['Profile'],1);
    expect(last['Brightness'],8);
    expect(last['Color'],0);
    final winner=Map.of(last);
    if(action=='dismiss'){
      expect(find.byTooltip('Cancel Auto'),findsNothing);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      return;
    }
    await tester.enterText(find.byType(TextField),'Skipper');
    await tester.pumpAndSettle();
    final match=find.text('Skipper Calibrated');
    expect(match.hitTestable(),findsOneWidget);
    if(action=='inspect'){
      await tester.longPress(match);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton,'Apply'));
      await tester.pumpAndSettle();
      expect(find.text('The photo changed. Choose an option again.'),findsOneWidget);
      expect(last,winner);
    }else{
      await tester.tap(match);
      await tester.pumpAndSettle();
      expect(last['Color'],1);
      for(final e in winner.entries){
        if(e.key!='Color')expect(last[e.key],e.value,reason:'Picker must preserve Auto setting ${e.key}');
      }
    }
    expect(find.byType(TextField),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
