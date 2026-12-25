// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async { await app.loadLanguagePacks(); });

  testWidgets('Lab cannot overwrite an Auto edit with a superseded panel', (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final gate=Completer<List<num>>();
    int held=0;
    Map last={};
    int renders=0;
    final proofs=<Map>[];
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
        case 'inkProof':proofs.add(Map.of(call.arguments as Map));return png;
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
    await tester.pump();await tester.pump(const Duration(milliseconds:50));
    expect(held,1);
    final lab=find.widgetWithText(AppBar,'Lab');
    Future<void> openLab()async{
      await tester.tap(find.byTooltip('Tools'));
      await tester.pump();await tester.pump(const Duration(milliseconds:450));
      final tile=find.text('Lab');
      if(tile.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(tile,150,scrollable:find.byType(Scrollable).last);
      }
      expect(tile.hitTestable(),findsOneWidget);
      await tester.tap(tile);await tester.pump();await tester.pump(const Duration(milliseconds:450));
      expect(lab,findsOneWidget);
    }
    await openLab();
    expect(proofs.length,4);
    expect(proofs.every((p)=>p['Profile']==0&&p['Brightness']==0),isTrue);
    gate.complete(<num>[60,.5,100]);
    await tester.pumpAndSettle();
    expect(last['Profile'],1);
    expect(last['Brightness'],8);
    expect(last['Color'],0);
    final winner=Map.of(last),count=renders;
    await tester.tap(find.text('Use A'));await tester.pumpAndSettle();
    expect(lab,findsNothing);
    expect(last,winner);expect(renders,count);
    expect(find.text('The photo changed. Choose an option again.'),findsOneWidget);
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    await openLab();
    expect(proofs.length,8);
    expect(proofs.skip(4).every((p)=>p['Profile']==1&&p['Brightness']==8),isTrue);
    final panels=find.descendant(of:find.byType(GridView),matching:find.byType(Image));
    expect(panels,findsNWidgets(4));
    await tester.tap(panels.at(1));await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
    expect(find.text('Use B'),findsOneWidget);
    await tester.tap(find.text('Use B'));await tester.pumpAndSettle();
    expect(lab,findsNothing);
    expect(last['Profile'],1);expect(last['Brightness'],8);
    expect(last['Dither'],2);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
