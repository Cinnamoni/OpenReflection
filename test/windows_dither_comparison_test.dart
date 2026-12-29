// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  const methods=['Profile default','','Official','Adaptive','No Dithering','Adaptive ordered','Silk','Violet Fidelity'];
  const catalog={'Profile':['Default','Manga'],'Color':['Off','Skipper'],'defaultColor':1,
    'Dither':methods,'Mono':['Profile default','','Adaptive'],'Texture':['Off'],'Filter':['Natural'],
    'languageCode':'en','projectTags':'{}'};
  test('Dither comparison preserves stable visible IDs, Mono catalogue and PC-98 guard',(){
    expect(app.desktopDitherComparisonIds(catalog,{'Profile':0,'Dither':6,'PC-98':0}),[6,2,3,4,5,0]);
    expect(app.desktopDitherComparisonIds(catalog,{'Profile':1,'Dither':2,'PC-98':0}),[2,0]);
    expect(app.desktopDitherComparisonIds(catalog,{'Profile':0,'Dither':0,'PC-98':1}),isEmpty);
    expect(app.desktopDitherComparisonIds(catalog,{'Profile':9,'Dither':0,'PC-98':0}),isEmpty);
  });

  testWidgets('Windows fixed recipe comparison labels, retries, changes only dither and cancels safely',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),proofs=<Map>[],renders=<Map>[];
    bool badB=true;
    Completer<Uint8List?>? gate;
    int clears=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return catalog;
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','proEdit':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [-1,800,1000,1,png];
        case 'snapshot':case 'optionPreview':return png;
        case 'draft':return {'bytes':png};
        case 'render':renders.add(Map.of(call.arguments as Map));return {'bytes':png,'thumb':png};
        case 'inkProof':
          final args=Map.of(call.arguments as Map);
          if(args.containsKey('labIndex')){
            proofs.add(args);
            if(args['labIndex']==1){
              if(badB)return Uint8List.fromList([1,2,3]);
              if(gate!=null)return gate!.future;
            }
          }
          return png;
        case 'closeOptions':clears++;return null;
        case 'saveProject':return true;
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    Finder panel(int i)=>find.byKey(ValueKey('windows-dither-panel-$i'));
    final comparison=find.widgetWithText(AppBar,'Compare dithering methods');
    Future<void> openCompare()async{
      await tap(find.widgetWithText(SubmenuButton,'View'));
      await tap(find.text('Compare dithering methods'));
      expect(comparison,findsOneWidget);
    }
    Future<void> decodePanel(int i)async{
      final image=find.descendant(of:panel(i),matching:find.byType(Image));
      expect(image,findsOneWidget);
      await tester.runAsync(()=>precacheImage(tester.widget<Image>(image).image,tester.element(image)));
      await tester.pumpAndSettle();
    }
    app.main();await tester.pumpAndSettle();
    await tap(find.text('Choose photo'));
    await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
    final original=Map.of(renders.last);
    final baselineCount=renders.length;
    await openCompare();
    expect(proofs.length,4);
    expect(proofs.map((p)=>p['Dither']).toSet().length,4);
    expect(proofs.map((p)=>p['labIndex']),[0,1,2,3]);
    for(final p in proofs){
      expect(p['paper'],0);
      for(final e in p.entries)if(!['Dither','paper','labIndex'].contains(e.key))
        expect(e.value,original[e.key],reason:'Same opening recipe: ${e.key}');
    }
    for(int i=0;i<4;i++){
      final label=app.catalogDisplayName('Dither',methods[proofs[i]['Dither'] as int]);
      expect(find.descendant(of:panel(i),matching:find.text(label)),findsOneWidget);
    }
    expect(find.byType(DropdownButton<int>),findsOneWidget,reason:'Method is the only editable field');
    expect(renders.length,baselineCount);
    final retry=find.descendant(of:panel(1),matching:find.byTooltip('Retry preview'));
    expect(retry,findsOneWidget);
    badB=false;gate=Completer<Uint8List?>();
    // Select the failed panel itself away from the nested retry button;
    // panel selection is also the deliberate per-panel retry action.
    await tester.tapAt(tester.getTopLeft(panel(1))+const Offset(24,56));
    await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(panel(1)).properties.selected,isTrue);
    expect(proofs.last['labIndex'],1);
    expect(proofs.length,5);
    final useB=find.byKey(const ValueKey('windows-dither-apply'));
    expect(useB,findsOneWidget);
    expect(tester.widget<TextButton>(useB).onPressed,isNull);
    gate!.complete(png);gate=null;await tester.pumpAndSettle();
    await decodePanel(1);
    expect(tester.widget<TextButton>(useB).onPressed,isNotNull);
    await tap(find.byKey(const ValueKey('windows-dither-choices')));
    // Hidden native method and already-used methods aren't offered.
    expect(find.text('Dither · Violet Fidelity'),findsNothing);
    await tap(find.text('Dither · ${app.catalogDisplayName("Dither","Silk")}'));
    await decodePanel(1);
    expect(proofs.last['Dither'],6);
    expect(renders.length,baselineCount);
    await tap(useB);
    expect(comparison,findsNothing);
    await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
    expect(renders.last['Dither'],6);
    for(final e in original.entries)if(e.key!='Dither')expect(renders.last[e.key],e.value,reason:e.key);
    final afterApply=renders.length;
    await openCompare();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(comparison,findsNothing);expect(renders.length,afterApply);
    expect(clears,greaterThanOrEqualTo(2));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
