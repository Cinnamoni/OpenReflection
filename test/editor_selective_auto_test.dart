// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async { await app.loadLanguagePacks(); });

  for(final action in ['apply','cancel','retry'])
  testWidgets('Selective keeps a painted mask staged after Auto finishes: $action', (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final gate=Completer<List<num>>();
    int held=0;
    Map last={};
    final proofs=<Map>[];
    int renders=0;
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
        case 'optionPreview':
          final args=Map.of(call.arguments as Map);
          if(args['previewChannel']=='selective'){
            proofs.add(args);
            if(action=='retry'&&proofs.length==3)return null;
          }
          return png;
        case 'snapshot':return png;
        case 'render':renders++;last=Map.of(call.arguments as Map);return texture();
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
    // Open the actual Selective tool while Auto is working.
    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);
      await tester.pump(const Duration(milliseconds:100));
      await tester.tap(finder.last);await tester.pump();
      await tester.pump(const Duration(milliseconds:450));
    }
    await tap(find.text('Adjust'));
    await tap(find.byTooltip('Adjust options'));
    final item=find.text('Selective');
    if(item.hitTestable().evaluate().isEmpty){
      await tester.scrollUntilVisible(item,150,scrollable:find.byType(Scrollable).last);
    }
    await tap(item);
    final route=find.widgetWithText(AppBar,'Selective');
    expect(route,findsOneWidget);
    await tester.drag(find.byType(Image).last,const Offset(40,35));
    await tester.pump(const Duration(milliseconds:250));await tester.pump();
    expect(proofs.length,1);expect(proofs.last['@count'],greaterThan(0));
    tester.widget<Slider>(find.byType(Slider).last).onChanged!(30);
    await tester.pump(const Duration(milliseconds:250));await tester.pump();
    expect(proofs.length,2);
    final painted=Map.of(proofs.last);
    expect(painted['@brightness'],30);
    expect(painted['Brightness'],0);
    gate.complete(<num>[60,.5,100]);
    await tester.pumpAndSettle();
    expect(last['Profile'],1);expect(last['Brightness'],8);
    final winner=Map.of(last),count=renders;
    final apply=find.widgetWithText(TextButton,'Apply');
    await tester.tap(apply);await tester.pumpAndSettle();
    // Re-render the same mask using the current Auto recipe and allow the
    // user to review it before committing, rather than discard their work.
    expect(route,findsOneWidget);
    expect(last,winner);expect(renders,count);
    expect(proofs.length,3);
    expect(proofs.last['Brightness'],8);expect(proofs.last['Profile'],1);
    for(final e in painted.entries){
      if((e.key as String).startsWith('@'))expect(proofs.last[e.key],e.value);
    }
    if(action=='retry'){
      expect(tester.widget<TextButton>(apply).onPressed,isNull);
      expect(find.text('Retry preview'),findsOneWidget);
      final failed=Map.of(proofs.last);
      await tester.tap(find.text('Retry preview'));await tester.pumpAndSettle();
      expect(proofs.length,4);expect(proofs.last,failed);
    }
    expect(tester.widget<TextButton>(apply).onPressed,isNotNull);
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    if(action=='cancel'){
      await tester.pageBack();await tester.pumpAndSettle();
      expect(last,winner);expect(renders,count);
    }else{
      await tester.tap(apply);await tester.pumpAndSettle();
      expect(renders,count+1);
      expect(last['@count'],painted['@count']);
      expect(last['@brightness'],30);
      for(final e in winner.entries){
        if(!(e.key as String).startsWith('@'))expect(last[e.key],e.value);
      }
    }
    expect(route,findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
