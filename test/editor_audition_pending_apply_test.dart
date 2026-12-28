// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final catalogue in [false,true])
  testWidgets('Live audition applies only its verified large proof (catalogue=$catalogue)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),pending=Completer<Object?>(),closeGate=Completer<void>();
    final proofs=<Map>[];
    bool holdCleanup=false;
    int renders=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','Golden Hour','People','Cel Shade'],
          'defaultColor':1,'Color':['Off','Skipper','Amber Light'],
          'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','Serpentine Jarvis','No Dithering'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[4]};
        case 'settings':return {'proEdit':true,'presets':'{}','hardware':'skipper'};
        case 'setting':case 'saveProject':return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':case 'inkProof':return png;
        case 'optionPreview':
          final args=call.arguments as Map;
          if(args['proofSlot']=='audition'){
            proofs.add(Map.of(args));
            if(proofs.length==2)return pending.future;
            return {'texture':90};
          }
          return png;
        case 'closeOptions':
          if(holdCleanup){holdCleanup=false;await closeGate.future;}
          return null;
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.text('Choose photo'));
    await tap(find.text('Looks'));
    await tap(find.byTooltip('Looks options'));
    await tap(find.byTooltip('Try options live'));
    final audition=find.widgetWithText(AppBar,'Try options live');
    final apply=find.widgetWithText(FilledButton,'Apply');
    expect(audition,findsOneWidget);
    expect(proofs,hasLength(1));
    final before=Map.of(last),count=renders;
    final oldApply=tester.widget<FilledButton>(apply).onPressed!;
    if(catalogue){
      final full=find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Full catalogue');
      holdCleanup=true;
      tester.widget<IconButton>(full).onPressed!();
      // A previously painted action must respect the synchronous lock
      // before the catalogue or its loading state has even been painted.
      oldApply();
      await tester.pump();await tester.pump(const Duration(milliseconds:350));
      expect(audition,findsOneWidget,reason:'Apply cannot dismiss audition during catalogue cleanup');
      expect(last,before);
      expect(tester.widget<FilledButton>(apply).onPressed,isNull);
      closeGate.complete();await tester.pumpAndSettle();
      expect(find.byType(TextField),findsOneWidget);
      await tester.enterText(find.byType(TextField),'Anime');await tester.pumpAndSettle();
      await tester.tap(find.text('Anime Classic').hitTestable().first);
      await tester.pump();await tester.pump(const Duration(milliseconds:500));
    }else{
      final tile=find.text('Anime Classic').hitTestable().last;
      expect(tile,findsOneWidget);
      await tester.tap(tile);
      // The tile changes selected and issues a proof synchronously; the
      // button from the preceding painted frame still has its callback.
    }
    oldApply();
    await tester.pump();await tester.pump(const Duration(milliseconds:350));
    expect(audition,findsOneWidget,reason:'Apply cannot commit an option whose large preview is pending');
    expect(last,before);expect(renders,count);
    expect(proofs,hasLength(2));
    expect(proofs.last['Profile'],1);
    expect(tester.widget<FilledButton>(apply).onPressed,isNull);
    pending.complete(null);await tester.pumpAndSettle();
    final retry=find.text('Retry preview');
    expect(retry,findsOneWidget);
    expect(find.byKey(const ValueKey('audition-pending-art')),findsNothing,reason:'A failed proof never masquerades as a ready thumbnail');
    oldApply();await tester.pumpAndSettle();
    expect(audition,findsOneWidget);expect(last,before);
    await tap(retry);
    expect(proofs,hasLength(3));
    expect(proofs.last,proofs[1]);
    oldApply();await tester.pumpAndSettle();
    expect(audition,findsOneWidget,reason:'Old Apply cannot approve a later proof');
    expect(last,before);
    await tap(apply);
    expect(audition,findsNothing);
    expect(last['Profile'],1);
    expect(renders,count+1);
    for(final e in proofs.last.entries){
      if(!['previewWidth','proofSession','proofSlot'].contains(e.key)){
        expect(last[e.key],e.value,reason:'Apply only the verified option recipe');
      }
    }
    await tap(find.byTooltip('Undo'));
    expect(last,before);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
