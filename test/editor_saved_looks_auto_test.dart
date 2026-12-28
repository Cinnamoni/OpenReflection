import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'support/focused_auto.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async { await app.loadLanguagePacks(); });

  for(final action in ['apply','inspect','save'])testWidgets(
      'Saved looks $action after the focused Auto results close', (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final gate=Completer<List<num>>();
    int held=0;
    Map last={};
    Map bank={"Warm proof":{"Brightness":13,"Border":50}};
    Map texture()=>{'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,
            'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
              'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis',
              'Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':jsonEncode(bank),'hardware':'skipper','proEdit':true};
        case 'presets':bank=jsonDecode(call.arguments as String);return true;
        case 'projects':return [];
        case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':return png;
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
    expectAutoFocused(tester);
    expect(find.text('Saved looks'),findsNothing);
    gate.complete(<num>[60,.5,100]);
    await closeAutoSuggestions(tester);
    expect(last['Profile'],1);
    expect(last['Brightness'],8);
    expect(last['Color'],0);
    final winner=Map.of(last);
    // Open the actual Saved looks sheet after the focused run.
    final rail=find.text('Looks').last;
    await tester.ensureVisible(rail);
    await tester.pump(const Duration(milliseconds:100));
    expect(rail.hitTestable(),findsOneWidget);
    await tester.tap(rail);
    await tester.pump(const Duration(milliseconds:250));
    final options=find.byTooltip('Looks options');
    await tester.ensureVisible(options);
    await tester.pump(const Duration(milliseconds:100));
    expect(options.hitTestable(),findsOneWidget);
    await tester.tap(options);
    await tester.pump();
    await tester.pump(const Duration(milliseconds:450));
    final item=find.text('Saved looks');
    final panel=find.byKey(const ValueKey('option-panel-Looks'));
    if(item.hitTestable().evaluate().isEmpty){
      final scroll=find.descendant(of:panel,matching:find.byType(Scrollable)).first;
      for(int i=0;i<6&&item.hitTestable().evaluate().isEmpty;i++){
        await tester.drag(scroll,const Offset(0,-180));
        await tester.pump(const Duration(milliseconds:150));
      }
    }
    expect(item.hitTestable(),findsOneWidget);
    await tester.tap(item);
    await tester.pump();
    // Keep the same 450ms budget while advancing the outgoing and
    // incoming sheets on successive frames.
    for(int frame=0;frame<9;frame++){
      await tester.pump(const Duration(milliseconds:50));
    }
    final match=find.text('Warm proof');
    expect(match.hitTestable(),findsOneWidget);
    if(action=='inspect'){
      await tester.longPress(match);
      await tester.pump();
      await tester.pump(const Duration(milliseconds:450));
      await settleCatalogueProof(tester);
      expect(find.widgetWithText(FilledButton,'Apply').hitTestable(),findsOneWidget);
    }
    if(action=='inspect'){
      await tester.tap(find.widgetWithText(FilledButton,'Apply'));
      await tester.pumpAndSettle();
      expect(last['Brightness'],13);
      for(final e in winner.entries){
        if(e.key!='Brightness'&&!(e.key as String).startsWith('mix'))expect(last[e.key],e.value,reason:'Inspected look must preserve current setting ${e.key}');
      }
    }else if(action=='save'){
      await tester.tap(find.text('Save current look'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField),findsOneWidget);
      await tester.enterText(find.byType(TextField),'Auto winner');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(bank['Auto winner']['Profile'],1);
      expect(bank['Auto winner']['Brightness'],8);
      expect(bank['Auto winner'].containsKey('Border'),false);
      expect(last,winner);
    }else{
      await tester.tap(match);
      await tester.pumpAndSettle();
      expect(last['Brightness'],13);
      for(final e in winner.entries){
        if(e.key!='Brightness'&&!(e.key as String).startsWith('mix'))expect(last[e.key],e.value,reason:'Preserve current setting ${e.key}');
      }
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
