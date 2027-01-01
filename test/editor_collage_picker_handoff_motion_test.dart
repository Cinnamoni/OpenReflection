// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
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
  ])testWidgets('Collage picker waits for its outgoing menu ($mode,$reduced,$power,$desktop)',(tester)async{
    if(desktop)debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=desktop?const Size(980,680):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=power?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    final png=onePixelPng();
    Completer<List?>? pending;
    int picks=0,keeps=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':power?'Light':'Dark',
          'animationMode':mode,if(power)'renderBudget':'Power saving',
          if(power)'constrained':true,if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'projects':case 'list':return [];
        case 'photos':
          picks++;expect(call.arguments,true);
          if(pending!=null)return pending!.future;
          return [for(int i=1;i<=3;i++){'id':i,'w':1200,'h':1600,'png':png}];
        case 'collageKeep':keeps++;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.runAsync(()async{app.main();});await tester.pump();
    Future<void> waitFor(bool Function() condition)async{
      for(int i=0;i<150&&!condition();i++){
        await tester.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:15));});
        await tester.pump(const Duration(milliseconds:16));
      }
      expect(condition(),isTrue);await tester.pumpAndSettle();
    }
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);await tester.tap(f.last);await tester.pumpAndSettle();
    }
    final home=find.byKey(const ValueKey('home-create-collage'));
    await waitFor(()=>home.hitTestable().evaluate().isNotEmpty);await tap(home);
    final menu=find.byWidgetPredicate((w)=>w is PopupMenuButton<String>&&
      w.tooltip==app.tr('Add photos'));
    final choose=find.text('Choose 2–12 photos');
    if(choose.evaluate().isNotEmpty){await tester.tap(choose);}
    else{await tap(menu);await tester.tap(find.text('Replace all photos'));}
    await tester.pump();await waitFor(()=>keeps>0&&find.text('Open in editor').evaluate().isNotEmpty);
    final board=find.byKey(const Key('collage-board'));
    await tap(find.text('Grid'));await tap(find.text('Photo'));
    final slider=find.byType(Slider);
    await tester.tapAt(tester.getCenter(slider));await tester.pumpAndSettle();
    final zoom=tester.widget<Slider>(slider).value,rect=tester.getRect(board);
    expect(zoom,greaterThan(1));
    final animate=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power);
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_COLLAGE_MENU_CAPTURE'];
      if(dir==null||mode!='Full'||reduced)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${desktop?'light':'dark'}-$phase.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Future<ModalRoute<dynamic>> openMenu(String label)async{
      await tap(menu);final item=find.text(label);
      await tester.ensureVisible(item);await tester.pumpAndSettle();
      return ModalRoute.of(tester.element(item))!;
    }
    for(final label in ['Add photos','Replace all photos']){
      final prior=picks,priorKeeps=keeps;
      pending=Completer<List?>();
      final popup=await openMenu(label);
      bool closed=false;popup.completed.then((_)=>closed=true);
      if(label=='Add photos')await capture('menu');
      await tester.tap(find.text(label));await tester.pump();
      bool overlap=false;
      for(int i=0;i<35;i++){
        if(!closed&&picks>prior)overlap=true;
        if(i==3&&label=='Add photos')await capture('handoff');
        if(closed&&picks>prior)break;
        await tester.pump(const Duration(milliseconds:10));
      }
      print('COLLAGE PICKER $mode reduced=$reduced desktop=$desktop popup=${popup.transitionDuration} overlap=$overlap');
      expect(overlap,isFalse,reason:'Native chooser must not start over an exiting collage menu');
      expect(closed,isTrue);expect(picks,prior+1);
      expect(popup.transitionDuration,animate?const Duration(milliseconds:140):Duration.zero);
      expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isFalse);
      if(label=='Add photos')await capture('chooser');
      pending!.complete(null);pending=null;await tester.pumpAndSettle();
      expect(keeps,priorKeeps+1);
      expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isTrue);
      expect(tester.getRect(board),rect);expect(tester.widget<Slider>(slider).value,zoom);
    }
    if(animate){
      final prior=picks,priorKeeps=keeps;
      await openMenu('Add photos');await tester.tap(find.text('Add photos'));await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpAndSettle();
      expect(picks,prior,reason:'Do not launch a stale native picker after backgrounding during exit');
      expect(keeps,priorKeeps);
      expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isTrue);
    }
    // A naming dialog is a successor to Tools, not a second animated overlay.
    final beforeSavePicks=picks,beforeSaveKeeps=keeps;
    final tools=find.byWidgetPredicate((w)=>w is PopupMenuButton<int>&&w.tooltip==app.tr('Tools'));
    await tap(tools);
    final saveItem=find.text(app.tr('Save collage'));
    await tester.ensureVisible(saveItem);await tester.pumpAndSettle();
    final toolsPopup=ModalRoute.of(tester.element(saveItem))!;
    bool toolsClosed=false;toolsPopup.completed.then((_)=>toolsClosed=true);
    expect(toolsPopup.transitionDuration,animate?const Duration(milliseconds:140):Duration.zero);
    final naming=find.widgetWithText(AlertDialog,app.tr('Save collage'));
    await tester.tap(saveItem);await tester.pump();
    for(int i=0;i<40&&!toolsClosed;i++){
      expect(naming,findsNothing,reason:'Do not open naming before Tools finishes exiting');
      await tester.pump(const Duration(milliseconds:10));
    }
    expect(toolsClosed,isTrue);await tester.pumpAndSettle();
    expect(naming,findsOneWidget);await capture('save-naming');
    final nameRoute=ModalRoute.of(tester.element(naming))!;
    if(animate)expect(nameRoute.transitionDuration,greaterThan(Duration.zero));
    else expect(nameRoute.transitionDuration,Duration.zero);
    await tester.enterText(find.descendant(of:naming,matching:find.byType(TextFormField)),'Gallery draft');
    await tap(find.descendant(of:naming,matching:find.widgetWithText(TextButton,app.tr('Cancel'))));
    expect(naming,findsNothing);
    expect(picks,beforeSavePicks);expect(keeps,beforeSaveKeeps);
    expect(tester.getRect(board),rect);expect(tester.widget<Slider>(slider).value,zoom);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
