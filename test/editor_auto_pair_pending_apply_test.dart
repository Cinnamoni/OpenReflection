// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  for(final compact in [false,true])
  for(final scenario in ['candidate','display'])
  testWidgets('Auto comparison uses only its current verified pair ($scenario, compact=$compact)',(tester)async{
    tester.view.physicalSize=compact?const Size(390,844):const Size(360,740);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=compact?2:1;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:compact);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final pending=Completer<Object?>();
    final proofs=<Map>[];
    bool block=false;
    int renders=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,
          'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
            'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis','Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':compact?'Light':'Dark'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'snapshot':return png;
        case 'optionPreview':return png;
        case 'inkProof':
          if(call.arguments['proofSlot']!=null){
            proofs.add(Map.of(call.arguments as Map));
            if(block){block=false;return pending.future;}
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
    await tap('Choose photo');
    final opening=Map.of(last);
    await tap('Auto');
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    final winner=Map.of(last),count=renders;
    expect(winner,isNot(opening));
    expect(find.text('Auto suggestions'),findsOneWidget);
    await tap('Compare any two');
    final route=find.widgetWithText(AppBar,'Compare');
    final useB=find.widgetWithText(FilledButton,'Use B');
    expect(route,findsOneWidget);
    expect(proofs,hasLength(2));
    // Keep inspecting the same part of the photograph when a new pair is
    // rendered, including after an unsuccessful proof and retry.
    final artwork=find.byWidgetPredicate((w)=>w is Texture&&w.textureId==92);
    final viewport=find.ancestor(of:artwork,matching:find.byWidgetPredicate(
      (w)=>w is GestureDetector&&w.onScaleStart!=null)).first;
    Rect area()=>tester.getRect(viewport);
    Rect pixels()=>tester.getRect(artwork);
    Offset region(){
      final bounds=pixels(),centre=area().center;
      return Offset((centre.dx-bounds.left)/bounds.width,(centre.dy-bounds.top)/bounds.height);
    }
    final point=area().topLeft+Offset(area().width*.20,area().height*.25);
    await tester.tapAt(point);await tester.pump(const Duration(milliseconds:40));
    await tester.tapAt(point);await tester.pumpAndSettle();
    final factor=pixels().width/area().width,inspected=region();
    expect(factor,greaterThan(2));expect(inspected.dx,lessThan(.4));
    await tester.tap(find.byKey(const ValueKey('compare-axis')));await tester.pumpAndSettle();
    final divider=find.byIcon(Icons.swap_vert);
    expect(divider,findsOneWidget);
    await tester.drag(divider,Offset(0,area().height*.17));await tester.pumpAndSettle();
    final split=(tester.getCenter(divider).dy-area().top)/area().height;
    expect(split,greaterThan(.6));
    final scaffold=find.ancestor(of:route,matching:find.byType(Scaffold)).first;
    final frame=find.descendant(of:scaffold,matching:find.byWidgetPredicate(
      (w)=>w is AspectRatio&&w.aspectRatio==.75));
    final beforeFrame=tester.getRect(frame);
    final axis=find.byKey(const ValueKey('compare-axis'));
    final beforeAxis=tester.getRect(axis);
    final score=find.text('Score breakdown');
    final beforeScore=tester.getRect(score);
    final oldUse=tester.widget<FilledButton>(useB).onPressed!;
    final bBefore=proofs.last;
    block=true;
    if(scenario=='candidate'){
      final dropdown=tester.widget<DropdownButton<int>>(find.byType(DropdownButton<int>).last);
      final third=dropdown.items!.map((item)=>item.value!).firstWhere((id)=>id!=dropdown.value);
      dropdown.onChanged!(third);
    }else{
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip,'Ink pixels')).onSelected!(true);
    }
    // This is the enabled button from the previously painted proof. The
    // new candidate or simulation is still waiting for its native proof.
    oldUse();
    await tester.pump();await tester.pump(const Duration(milliseconds:350));
    expect(route,findsOneWidget,reason:'An old Use B must not apply an unverified pair');
    expect(last,winner);
    expect(renders,count);
    expect(useB,findsNothing);
    print('AUTO PAIR compact=$compact scenario=$scenario frame before=$beforeFrame pending=${frame.evaluate().length}');
    expect(frame,findsOneWidget,reason:'Keep the fitted proof footprint during refresh');
    expect(tester.getRect(frame),beforeFrame);
    expect(tester.getRect(axis),beforeAxis);
    expect(tester.getRect(score),beforeScore);
    expect(tester.widget<IconButton>(axis).onPressed,isNull);
    expect(tester.widget<IconButton>(find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Reset zoom')).onPressed,isNull);
    expect(artwork,findsNothing,reason:'Never show stale proof pixels under new labels or display mode');
    expect(find.byWidgetPredicate((w)=>w is Texture&&w.textureId==91),findsNothing);
    expect(find.byType(CircularProgressIndicator),findsOneWidget);
    expect(proofs.length,scenario=='candidate'?3:4);
    final newB=proofs.last;
    if(scenario=='candidate')expect(newB,isNot(bBefore));
    else expect(newB['paper'],0);
    pending.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('Retry preview'),findsOneWidget);
    expect(tester.getRect(frame),beforeFrame);
    expect(tester.getRect(axis),beforeAxis);
    expect(tester.getRect(score),beforeScore);
    expect(artwork,findsNothing);
    oldUse();await tester.pumpAndSettle();
    expect(route,findsOneWidget);
    expect(last,winner);
    await tap('Retry preview');
    expect(useB,findsOneWidget);
    expect(tester.getRect(frame),beforeFrame);
    expect(tester.getRect(axis),beforeAxis);
    expect(tester.getRect(score),beforeScore);
    expect(tester.widget<IconButton>(axis).onPressed,isNotNull);
    expect(divider,findsOneWidget,reason:'Changing a candidate or simulation must retain the comparison axis');
    expect(pixels().width/area().width,closeTo(factor,.001));
    expect(region().dx,closeTo(inspected.dx,.001));
    expect(region().dy,closeTo(inspected.dy,.001));
    expect((tester.getCenter(divider).dy-area().top)/area().height,closeTo(split,.001));
    oldUse();await tester.pumpAndSettle();
    expect(route,findsOneWidget,reason:'Old callback cannot approve a later completed proof');
    expect(last,winner);
    await tap('Use B');
    expect(route,findsNothing);
    expect(last,isNot(winner));
    expect(renders,count+1);
    for(final e in newB.entries){
      if(!['paper','distanceSim','proofSession','proofSlot'].contains(e.key)){
        expect(last[e.key],e.value,reason:'Apply verified candidate field ${e.key}');
      }
    }
    expect(last['paper'],winner['paper'],reason:'Display mode is not an edit');
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last,opening);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
