// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'support/focused_auto.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async { await app.loadLanguagePacks(); });

  for(final group in ['Looks','Dither'])
  testWidgets('Open $group options show the winning Auto recipe after focus unlocks', (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final gate=Completer<List<num>>();
    int held=0;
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
          return <num>[m['Profile']==1&&m['Brightness']==8&&m['Dither']==2?98:60,.5,100];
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
    expect(find.byKey(ValueKey('option-panel-$group')),findsNothing);
    gate.complete(<num>[60,.5,100]);
    await closeAutoSuggestions(tester);
    expect(last['Profile'],1);
    expect(last['Brightness'],8);expect(last['Dither'],2);
    // Reopen the actual live options only after Auto has finished.
    final rail=find.text(group=='Looks'?'Looks':'Dither').last;
    await tester.ensureVisible(rail);
    await tester.pump(const Duration(milliseconds:100));
    expect(rail.hitTestable(),findsOneWidget);
    await tester.tap(rail);
    await tester.pump(const Duration(milliseconds:250));
    final options=find.byTooltip(group=='Looks'?'Looks options':'Dither options');
    await tester.ensureVisible(options);
    await tester.pump(const Duration(milliseconds:100));
    expect(options.hitTestable(),findsOneWidget);
    await tester.tap(options);
    await tester.pump();
    await tester.pump(const Duration(milliseconds:450));
    final panel=find.byKey(ValueKey('option-panel-$group'));
    final key=group=='Looks'?'Profile':'Dither';
    final choice=find.byKey(ValueKey('option-choice-$key'));
    String title()=> (tester.widget<ListTile>(choice).title as Text).data!;
    expect(panel,findsOneWidget);
    expect(title(),app.catalogDisplayName(key,group=='Looks'?'Anime':'Adaptive'),
      reason:'The options need to describe the actual winning recipe');
    final slider=find.byKey(ValueKey(group=='Looks'?'option-slider-Brightness':'option-slider-Shadow cutoff'));
    if(slider.hitTestable().evaluate().isEmpty){
      await tester.scrollUntilVisible(slider,120,
        scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
    }
    expect(tester.widget<Slider>(slider).value,group=='Looks'?8:last['Shadow cutoff']);
    await tester.tap(find.byKey(const ValueKey('option-done')));await tester.pumpAndSettle();
    expect(last['Profile'],1);expect(last['Brightness'],8);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
