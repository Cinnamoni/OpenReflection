// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/focused_auto.dart';
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final outcome in ['cancel','complete','retry','resume','compact','cleanup','cleanup-error'])
  testWidgets('Auto focuses the editor until its verified result ($outcome)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final scoreGate=Completer<List<num>>();
    final renderGate=Completer<Map?>();
    final cleanupGate=Completer<void>();
    bool holdCleanup=false;
    final cleanupOrder=<String>[];
    var held=false,holdRender=false;int renders=0,scored=0,tiles=0;
    final closes=<Object?>[];
    Map last={},comparedB={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',
          for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland',
          'Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,'languageCode':'en',
          'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
            'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis','Fractal Adaptive',
            'Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'saveProject':return true;
        case 'snapshot':return png;
        case 'draft':return {'texture':300};
        case 'render':
          renders++;last=Map.of(call.arguments as Map);
          if(holdCleanup)cleanupOrder.add('render');
          if(holdRender){holdRender=false;return renderGate.future;}
          return {'texture':1200,'thumb':png};
        case 'optionPreview':
          if(call.arguments['previewPriority']=='tile')tiles++;
          return png;
        case 'inkProof':
          if(call.arguments['proofSlot']=='b')comparedB=Map.of(call.arguments as Map);
          return png;
        case 'closeOptions':
          closes.add(call.arguments);
          if(holdCleanup&&call.arguments!=true){
            cleanupOrder.add('close');
            await cleanupGate.future;
          }
          return null;
        case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail'])
          {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
        case 'scorePreviewBatch':return null;
        case 'scorePreview':
          final m=call.arguments as Map;
          if(m['autoMetrics']!=true)return 65.0;
          scored++;
          if(!held){held=true;return scoreGate.future;}
          if(m['autoNative']==true)return <num>[0,0,0,0];
          return <num>[m['Profile']==1&&m['Brightness']==8?98:60,.5,100];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    Finder button(String label)=>find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip==label);
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Fill'));
    final before=Map.of(last),beforeCount=renders;
    final oldHome=tester.widget<IconButton>(button('Home')).onPressed!;
    final oldTools=tester.widget<IconButton>(button('Tools')).onPressed!;
    final oldUndo=tester.widget<IconButton>(button('Undo')).onPressed!;
    // A collapsed drawer must still show the progress and Cancel control.
    await tap(find.byTooltip('Hide controls'));
    holdRender=outcome!='cancel';
    if(outcome=='compact'){
      tester.view.physicalSize=const Size(320,400);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
    }
    final auto=find.text('Auto').evaluate().isNotEmpty?find.text('Auto'):find.byTooltip('Auto');
    await tester.tap(auto);await tester.pump();await tester.pump(const Duration(milliseconds:100));
    expect(held,isTrue);
    expectAutoFocused(tester);
    expect(tester.widget<IconButton>(button('Undo')).onPressed,isNull);
    expect(find.widgetWithText(TextButton,'Done').evaluate().isNotEmpty||
        button('Done').evaluate().isNotEmpty,isTrue);
    oldHome();oldTools();oldUndo();
    await tester.pump(const Duration(milliseconds:100));
    expectAutoFocused(tester);
    expect(last,before);expect(renders,beforeCount);
    expect(tiles,0,reason:'Do not request result tiles while scoring is unfinished');
    if(outcome=='cancel'){
      await tester.tap(find.byTooltip('Cancel Auto'));
      scoreGate.complete(<num>[99,.5,100]);await tester.pumpAndSettle();
      expect(closes,contains(true));
      expect(last,before);expect(renders,beforeCount);
      expect(find.text('Auto suggestions'),findsNothing);
      expect(find.byKey(const ValueKey('drawerHandle')),findsOneWidget);
      expect(tester.widget<IconButton>(button('Tools')).onPressed,isNotNull);
    }else{
      scoreGate.complete(<num>[60,.5,100]);
      for(int i=0;i<100&&renders==beforeCount;i++)await tester.pump(const Duration(milliseconds:40));
      expect(renders,beforeCount+1);
      expect(find.text('Applying best result'),findsOneWidget);
      expect(find.text('Auto suggestions'),findsNothing);
      expect(tiles,0,reason:'No final result presentation before the winning preview is ready');
      expect(tester.widget<IconButton>(button('Tools')).onPressed,isNull);
      expect(tester.widget<IconButton>(button('Undo')).onPressed,isNull);
      // Back must not navigate away while the applied recipe is rendering.
      await tester.binding.handlePopRoute();await tester.pump();
      expect(find.text('Applying best result'),findsOneWidget);
      if(outcome=='resume'){
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
      }
      renderGate.complete(outcome=='retry'?null:{'texture':1200,'thumb':png});
      await tester.pump();await tester.pump(const Duration(milliseconds:400));
      if(outcome=='retry'){
        expect(find.text('Auto suggestions'),findsNothing);
        expect(find.text('Retry preview'),findsOneWidget);
        expect(tester.widget<IconButton>(button('Tools')).onPressed,isNotNull);
        final checks=scored;
        await tap(find.text('Retry preview'));
        expect(scored,checks,reason:'Retrying the winning render does not rescore');
      }else if(outcome=='resume'){
        expect(find.text('Auto suggestions'),findsNothing);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
      }
      await tester.pumpAndSettle();
      expect(find.text('Auto suggestions'),findsOneWidget);
      final comparison=find.text('Compare any two');
      await tester.ensureVisible(comparison);await tester.pumpAndSettle();
      expect(comparison.hitTestable(),findsOneWidget);
      expect(find.text('Best score'),findsOneWidget);
      expect(find.text('Applied'),findsOneWidget);
      final scores=tester.widgetList<Text>(find.byWidgetPredicate((w)=>
        w is Text&&RegExp(r'^\d+\.\d/100$').hasMatch(w.data??'')))
        .map((w)=>double.parse(w.data!.split('/').first)).toList();
      expect(scores.length,greaterThanOrEqualTo(2));
      expect(scores,[...scores]..sort((a,b)=>b.compareTo(a)),
        reason:'Display ranked options from highest score to lowest');
      expect(tiles,greaterThanOrEqualTo(2));
      expect(last['Profile'],1);expect(last['Brightness'],8);expect(last['fill'],1);
      if(outcome.startsWith('cleanup')){
        final winner=Map.of(last),beforeApply=renders;
        await tap(comparison);
        expect(find.text('Use B'),findsOneWidget);
        final chosen=Map.of(comparedB)..remove('proofSession')..remove('proofSlot')..remove('paper')..remove('distanceSim');
        expect(chosen.entries.any((e)=>winner[e.key]!=e.value),isTrue);
        holdCleanup=true;
        addTearDown((){if(!cleanupGate.isCompleted)cleanupGate.complete();});
        await tap(find.text('Use B'));
        expect(find.text('Auto suggestions'),findsNothing);
        expect(cleanupOrder.first,'close',reason:'Native cleanup is queued before applying the next recipe');
        expect(cleanupGate.isCompleted,isFalse);
        final appliedWhilePending=renders==beforeApply+1;
        final alternative=Map.of(last);
        // Editing after the sheet has dismissed must preserve the chosen
        // recipe, even if the platform has not acknowledged cleanup yet.
        if(find.byTooltip('Show controls').evaluate().isNotEmpty)await tap(find.byTooltip('Show controls'));
        await tap(find.text('Fit'));
        expect(last['fill'],0);
        if(outcome=='cleanup-error')cleanupGate.completeError(StateError('Preview cleanup failed'));
        else cleanupGate.complete();
        await tester.pumpAndSettle();
        expect(last['fill'],0);
        for(final e in chosen.entries){
          if(e.key!='fill'&&winner[e.key]!=e.value)expect(last[e.key],e.value,reason:'Keep the selected B recipe after a subsequent crop edit (${e.key})');
        }
        expect(appliedWhilePending,isTrue,reason:'Apply the selected result before awaiting cleanup acknowledgement');
        await tap(button('Undo'));
        expect(last,alternative);
      }else{
        await closeAutoSuggestions(tester);
      }
      await tester.pump(const Duration(seconds:2));await tester.pumpAndSettle();
      expect(find.text('Auto suggestions'),findsNothing,reason:'Present results just once');
      expect(tester.widget<IconButton>(button('Tools')).onPressed,isNotNull);
      await tap(button('Undo'));
      expect(last,before);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
