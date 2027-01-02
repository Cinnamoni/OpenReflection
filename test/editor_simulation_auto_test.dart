import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'support/focused_auto.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async { await app.loadLanguagePacks(); });

  testWidgets('Frame simulation is locked during Auto and preserves the winner', (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final gate=Completer<List<num>>();
    int held=0;
    Map last={};
    Map? refreshed;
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
          return <num>[m['Profile']==1&&m['Brightness']==8?98:60,.5,100];
        case 'refreshProof':
          refreshed=Map.of(call.arguments as Map);
          return null; // Older host: the final fallback render exposes every applied setting.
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
    expect(find.text('Frame simulation'),findsNothing);
    gate.complete(<num>[60,.5,100]);
    await closeAutoSuggestions(tester);
    expect(last['Profile'],1);
    expect(last['Brightness'],8);
    final winner=Map.of(last);
    // The simulation sheet becomes available after the result handoff.
    await tester.tap(find.byTooltip('Tools'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:450));
    final simulation=find.text('Simulation');
    if(simulation.hitTestable().evaluate().isEmpty){
      // Scroll the Tools sheet without waiting for the held Auto animation.
      await tester.drag(find.byType(Scrollable).last,const Offset(0,-240));
      await tester.pump(const Duration(milliseconds:250));
    }
    await tester.ensureVisible(simulation);
    await tester.pump(const Duration(milliseconds:100));
    await tester.tap(simulation);
    await tester.pump();
    // Preserve the same 450ms budget while advancing both the outgoing
    // Tools sheet and the incoming Simulation sheet on successive frames.
    for(int frame=0;frame<9;frame++){
      await tester.pump(const Duration(milliseconds:50));
    }
    expect(find.text('Frame simulation'),findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip,'Warm'));
    await tester.pump();
    final preview=find.text('Preview on frame');
    await tester.ensureVisible(preview);
    await tester.pumpAndSettle();
    expect(preview.hitTestable(),findsOneWidget);
    await tester.tap(preview);
    await tester.pumpAndSettle();
    expect(find.text('Frame simulation'),findsNothing);
    expect(refreshed,isNotNull);
    expect(refreshed!['light'],1);
    expect(last['paper'],1);
    expect(last['light'],1);
    for(final e in winner.entries){
      if(!['paper','light','distanceSim'].contains(e.key)){
        expect(last[e.key],e.value,reason:'Simulation must not overwrite ${e.key}');
      }
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for(final language in ['en','ar'])testWidgets('Windows frame simulation is a responsive explicit preview form ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng();
    final recipes=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':language};
        case 'projects':case 'list':return [];
        case 'pick':case 'saveProject':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':return png;
        case 'draft':return {'texture':300};
        case 'render':recipes.add(Map.of(call.arguments as Map));return {'texture':1200,'thumb':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));
    await tester.pumpAndSettle();
    expect(recipes,isNotEmpty);
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    Finder chip(String key,int id)=>find.byKey(ValueKey('windows-simulation-$key-$id'));
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    Future<void> open()async{
      await tap(find.widgetWithText(SubmenuButton,app.tr('View')));
      await tap(find.widgetWithText(MenuItemButton,app.tr('Frame simulation')));
      expect(dialog,findsOneWidget);
    }
    await open();
    final lighting=find.byKey(const ValueKey('windows-simulation-light'));
    final distance=find.byKey(const ValueKey('windows-simulation-distanceSim'));
    expect(tester.getRect(lighting).left,closeTo(tester.getRect(distance).left,1));
    expect(tester.getRect(lighting).width,closeTo(tester.getRect(distance).width,1));
    final before=Map.of(recipes.last);
    await tap(chip('light',1));await tap(chip('distanceSim',1));
    expect(recipes.last,before);
    tester.view.physicalSize=const Size(560,640);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    expect(tester.widget<ChoiceChip>(chip('light',1)).selected,isTrue);
    expect(tester.widget<ChoiceChip>(chip('distanceSim',1)).selected,isTrue);
    final afterResize=recipes.length;
    await tap(find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel'))));
    expect(recipes.length,afterResize,reason:'Cancel does not render a new edit');
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.view.physicalSize=const Size(1280,900);await tester.pumpAndSettle();
    await open();
    expect(tester.widget<ChoiceChip>(chip('light',0)).selected,isTrue);
    expect(tester.widget<ChoiceChip>(chip('distanceSim',0)).selected,isTrue);
    final original=Map.of(recipes.last);
    await tap(chip('light',1));await tap(chip('distanceSim',1));
    await tap(find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Preview on frame'))));
    final applied=recipes.last;
    expect(applied['paper'],1);
    expect(applied['light'],1);
    expect(applied['distanceSim'],1);
    for(final e in original.entries)if(!['paper','light','distanceSim'].contains(e.key))
      expect(applied[e.key],e.value,reason:'Simulation cannot change ${e.key}');
    final status=find.byKey(const ValueKey('windows-simulation-status'));
    final title=find.byKey(const ValueKey('windows-simulation-status-title'));
    final previewOnly=find.byKey(const ValueKey('windows-simulation-status-preview'));
    final detail=find.byKey(const ValueKey('windows-simulation-status-detail'));
    final close=find.byKey(const ValueKey('windows-simulation-close'));
    tester.view.physicalSize=const Size(1440,900);await tester.pumpAndSettle();
    expect(status,findsOneWidget);
    expect(tester.widget<Text>(previewOnly).data,app.tr('Preview only'));
    expect(tester.widget<Text>(detail).data,contains(app.tr('Warm')));
    expect(tester.widget<Text>(detail).data,contains(app.tr('60 cm')));
    expect(tester.getSize(status).height,34);
    expect(tester.getSize(close),const Size.square(34));
    expect(tester.getRect(title).center.dy,closeTo(tester.getRect(previewOnly).center.dy,1));
    final beforeReflow=recipes.length;
    tester.platformDispatcher.textScaleFactorTestValue=1.25;
    tester.view.physicalSize=const Size(1100,800);await tester.pumpAndSettle();
    final bounds=tester.getRect(status);
    for(final part in [title,previewOnly,detail,close]){
      expect(bounds.contains(tester.getRect(part).center),isTrue);
      expect(tester.getRect(part).bottom,lessThanOrEqualTo(bounds.bottom));
    }
    expect(close.hitTestable(),findsOneWidget);
    expect(recipes.length,beforeReflow);
    await tap(close);
    expect(status,findsNothing);
    expect(recipes.last['paper'],0);
    for(final e in applied.entries)if(!['paper','light','distanceSim'].contains(e.key))
      expect(recipes.last[e.key],e.value);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
    app.selectAppLanguage('en');
  });

}
