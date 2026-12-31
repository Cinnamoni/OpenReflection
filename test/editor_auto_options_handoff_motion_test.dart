// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced,power,desktop) in [
    ('Full',false,false,false),('Full',false,true,true),
    ('Full',true,false,false),('Off',false,false,false),
    ('Minimal',false,false,true),('Adaptive',false,false,false),
    ('Adaptive',false,true,true),
  ])testWidgets('Auto More options uses sequential dialogs ($mode,$reduced,$power,$desktop)',(tester)async{
    if(desktop)debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=desktop?const Size(980,680):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=power?1.5:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    final png=onePixelPng();
    int renders=0,scores=0,drafts=0,writes=0;
    Map last={},saved={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,
          'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
          'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis','Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':jsonEncode(saved),'hardware':'skipper','appearance':power?'Light':'Dark','learnAuto':false,
          'animationMode':mode,if(power)'renderBudget':'Power saving',
          if(power)'constrained':true,if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':case 'optionPreview':return png;
        case 'render':renders++;last=Map.of(call.arguments as Map);
          return {'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
        case 'draft':drafts++;return {'texture':13};
        case 'saveProject':return true;
        case 'presets':writes++;saved=jsonDecode(call.arguments as String);return true;
        case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail'])
          {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
        case 'scorePreviewBatch':return null;
        case 'scorePreview':
          final m=call.arguments as Map;
          if(m['autoMetrics']!=true)return 65.0;
          scores++;
          if(m['autoNative']==true)return <num>[0,0,0,0];
          return <num>[m['Profile']==1&&m['Brightness']==8?98:60,.5,100];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.text('Choose photo'));await tap(find.text('Auto'));
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    final sheet=find.text('Auto suggestions'),menu=find.byTooltip('More options');
    final dialog=find.byType(AlertDialog,skipOffstage:false),before=Map.of(last);
    final count=renders,scored=scores,d=drafts;
    expect(sheet,findsOneWidget);
    final animate=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power);
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_AUTO_MENU_CAPTURE'];
      if(dir==null||mode!='Full'||reduced)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${desktop?'light':'dark'}-$phase.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Future<ModalRoute<dynamic>> openMenu(String action)async{
      await tap(menu);final choice=find.text(action);await tester.ensureVisible(choice);await tester.pumpAndSettle();
      return ModalRoute.of(tester.element(choice))!;
    }
    Future<(ModalRoute<dynamic>,bool)> openDialog(String action)async{
      final popup=await openMenu(action);
      bool closed=false;popup.completed.then((_)=>closed=true);
      if(action=='Combine')await capture('menu');
      await tester.tap(find.text(action));await tester.pump();
      bool overlap=false;
      for(int i=0;i<45;i++){
        if(!closed&&dialog.evaluate().isNotEmpty)overlap=true;
        if(i==3&&action=='Combine')await capture('menu-exit');
        if(closed&&dialog.evaluate().isNotEmpty)break;
        await tester.pump(const Duration(milliseconds:10));
      }
      await tester.pumpAndSettle();
      expect(closed,isTrue);expect(dialog,findsOneWidget);
      return (popup,overlap);
    }
    final mix=await openDialog('Combine');
    final mixRoute=ModalRoute.of(tester.element(dialog))!;
    expect(find.byType(DropdownButton<int>),findsNWidgets(3));
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();expect(dialog,findsNothing);
    expect(scores,scored);expect(renders,count);expect(last,before);
    final save=await openDialog('Save as Profile');
    final nameRoute=ModalRoute.of(tester.element(dialog))!;
    await tester.enterText(find.descendant(of:dialog,matching:find.byType(TextField)),'Gallery candidate');
    // The Windows name form enables Save on the first frame after valid input.
    await tester.pump();
    if(desktop){
      final primary=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,'Save'));
      expect(tester.widget<FilledButton>(primary).onPressed,isNotNull);
    }
    bool nameClosed=false;nameRoute.completed.then((_)=>nameClosed=true);
    await tester.tap(find.descendant(of:dialog,matching:find.text('Save')));await tester.pump();
    bool writeOverlap=false;
    for(int i=0;i<35;i++){
      if(!nameClosed&&writes>0)writeOverlap=true;
      if(i==3)await capture('name-exit');
      if(nameClosed&&writes>0)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    await tester.pumpAndSettle();
    print('AUTO OPTIONS $mode reduced=$reduced desktop=$desktop menuOverlap=${mix.$2}/${save.$2} writeOverlap=$writeOverlap');
    expect(mix.$2||save.$2,isFalse,reason:'Dialogs must wait for the More options popup to finish');
    expect(writeOverlap,isFalse,reason:'Save profile must wait for the dialog to leave');
    for(final popup in [mix.$1,save.$1])expect(popup.transitionDuration,animate?const Duration(milliseconds:140):Duration.zero);
    for(final route in [mixRoute,nameRoute])expect(route.transitionDuration,animate?greaterThan(Duration.zero):Duration.zero);
    expect(writes,1);expect(saved.containsKey('Gallery candidate'),isTrue);
    expect(saved['Gallery candidate'].containsKey('zoom'),isFalse);
    if(animate){
      await openMenu('Combine');await tester.tap(find.text('Combine'));await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpAndSettle();
      expect(dialog,findsNothing,reason:'Do not open a delayed Combine dialog after leaving the app');
      expect(sheet,findsOneWidget);
    }
    expect(last,before);expect(renders,count);expect(drafts,d);expect(scores,scored);
    expect(writes,1);
    if(mode=='Full'&&!reduced&&!desktop){
      // A real mixed recipe must start scoring after the dialog leaves.
      // The winning edit remains unchanged until the user applies a result.
      final refinement=await openDialog('Combine');expect(refinement.$2,isFalse);
      final dither=find.byType(DropdownButton<int>).last;
      await tap(dither);
      final ordered=find.text('Dither · Ordered').last;
      await tap(ordered);
      final confirmation=ModalRoute.of(tester.element(dialog))!;
      bool closed=false;confirmation.completed.then((_)=>closed=true);
      await tester.tap(find.descendant(of:dialog,matching:find.text('Preview')));await tester.pump();
      bool scoreOverlap=false;
      for(int i=0;i<40;i++){
        if(!closed&&scores>scored)scoreOverlap=true;
        if(closed&&scores>scored)break;
        await tester.pump(const Duration(milliseconds:10));
      }
      await tester.pumpAndSettle();
      expect(scoreOverlap,isFalse);expect(closed,isTrue);expect(scores,greaterThan(scored));
      expect(find.text('Starting point'),findsOneWidget);
      expect(sheet,findsOneWidget);expect(last,before);expect(renders,count);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
