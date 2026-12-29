// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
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
  final red=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC');
  for(final (mode,reduced,pro,light,fromRecent,power,ready,desktopSize) in [
    ('Full',false,false,false,true,false,false,null),
    ('Full',false,true,true,true,true,false,null),
    ('Full',false,true,false,false,false,false,null),
    ('Full',false,false,false,true,false,true,null),
    ('Off',false,false,false,true,false,false,null),
    ('Full',true,false,true,true,false,false,null),
    ('Minimal',false,true,false,true,false,false,null),
    (null,false,false,false,true,true,false,null),
    ('Full',false,false,false,true,false,false,const Size(1280,800)),
    ('Full',false,true,true,true,true,false,const Size(1280,800)),
    ('Off',false,false,false,true,false,false,const Size(1280,800)),
    ('Full',true,false,true,true,false,false,const Size(1280,800)),
    ('Full',false,false,false,true,false,false,const Size(900,680)),
  ])testWidgets('Editor returns over one prepared Home surface ($mode,reduced=$reduced,pro=$pro,light=$light,fromRecent=$fromRecent,power=$power,ready=$ready,desktop=$desktopSize)',(tester)async{
    final desktop=desktopSize!=null,viewport=desktopSize??const Size(390,844);
    if(desktop){
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    }
    tester.view.physicalSize=viewport;tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final png=onePixelPng(),index=Completer<List<dynamic>>(),settings=Completer<Map>(),release=Completer<bool>();
    final draft=Completer<Map>(),initialRender=Completer<Map>(),newThumb=Completer<Uint8List>();
    final thumbReads=<String,int>{};
    Map? lastRecipe;int opens=0;
    int lists=0,settingsReads=0,releases=0,renders=0,saves=0;
    bool returning=false;
    List row(String id,int timestamp)=>desktop?[id,timestamp,null,1000,timestamp]:[id,timestamp,png];
    final rows=[row('a',1700000000000),row('b',1699990000000)];
    final prefs={'hardware':'skipper','presets':'{}','appearance':light?'Light':'Dark','proEdit':pro,
      if(mode!=null)'animationMode':mode,if(mode!=null)'motionConstrained':false,
      if(power)'renderBudget':'Power saving',if(power)'constrained':true};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':settingsReads++;return returning?settings.future:prefs;
        case 'projects':lists++;if(desktop)expect(call.arguments,isTrue);return returning?index.future:rows;
        case 'projectThumb':
          final id=call.arguments as String;thumbReads[id]=(thumbReads[id]??0)+1;
          return id=='new'?newThumb.future:png;
        case 'list':return [];
        case 'pick':return true;
        case 'openProject':opens++;return jsonEncode({'edit':app.editorDefaults(1),'past':[],'future':[]});
        case 'source':return [-1,800,1000,1];
        case 'draft':return desktop?draft.future:{'bytes':red};
        case 'render':renders++;lastRecipe=Map.of(call.arguments as Map);return desktop?initialRender.future:{'bytes':red,'thumb':red};
        case 'saveProject':saves++;return true;
        case 'releaseSource':releases++;return release.future;
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    addTearDown((){
      if(!index.isCompleted)index.complete(rows);
      if(!settings.isCompleted)settings.complete(prefs);
      if(!release.isCompleted)release.complete(true);
      if(!draft.isCompleted)draft.complete({'bytes':red});
      if(!initialRender.isCompleted)initialRender.complete({'bytes':red,'thumb':red});
      if(!newThumb.isCompleted)newThumb.complete(png);
    });
    app.main();await tester.pumpAndSettle();
    final home=find.byKey(const ValueKey('home-dashboard')),
      homeSurface=find.byKey(const ValueKey('studio-home-surface')),
      editorSurface=find.byKey(const ValueKey('studio-destination-surface')),
      proof=find.byKey(const ValueKey('editor-byte-proof')),
      choose=find.byKey(const ValueKey('home-choose-photo')),
      entrance=find.byKey(const ValueKey('home-page-opening-translation'));
    Finder tileImage(String id)=>find.descendant(of:find.byKey(ValueKey('home-open-project-$id')),matching:find.byType(Image));
    if(desktop){
      for(int i=0;i<12&&tileImage('a').evaluate().isEmpty;i++)await tester.pump();
      for(final id in ['a','b']){
        final tile=tileImage(id);expect(tile,findsOneWidget);
        await tester.runAsync(()=>precacheImage(tester.widget<Image>(tile).image,tester.element(tile)));
      }
      await tester.pumpAndSettle();
      expect(thumbReads,{'a':1,'b':1});
    }
    final normal=Theme.of(tester.element(choose)).colorScheme.primary;
    final homeBefore=tester.getRect(home);
    await tester.tap(fromRecent?find.byKey(const ValueKey('home-open-project-a')):choose);
    if(desktop){
      for(int i=0;i<8;i++)await tester.pump();
      await tester.pump(const Duration(milliseconds:400));
      expect(home,findsOneWidget);
      expect(tester.getRect(home),homeBefore);
      expect(entrance,findsNothing,reason:'Hold the real Home until byte proof decodes');
      expect(proof,findsNothing);
      expect(opens,1);
      draft.complete({'bytes':red});
    }
    for(int i=0;i<25&&proof.evaluate().isEmpty;i++){
      await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:30)));await tester.pump();
    }
    expect(proof,findsOneWidget);
    await tester.runAsync(()=>precacheImage(tester.widget<Image>(proof).image,tester.element(proof)));
    if(desktop){
      final dx=()=>tester.widget<FractionalTranslation>(entrance).translation.dx;
      final moves=mode=='Full'&&!reduced;
      expect(find.byKey(const ValueKey('windows-editor-workspace')),desktopSize!.width>=1080?findsOneWidget:findsNothing);
      if(moves){
        expect(home,findsOneWidget);
        expect(dx(),greaterThan(0));
        final first=dx();
        await tester.pump(const Duration(milliseconds:64));
        expect(dx(),lessThan(first));
        expect(dx(),greaterThan(0));
        expect(tester.getRect(home),homeBefore);
      }else{expect(dx(),0);}
      initialRender.complete({'bytes':red,'thumb':red});
    }
    await tester.pumpAndSettle();
    if(pro)expect(Theme.of(tester.element(proof)).colorScheme.primary,isNot(normal));
    expect(home,findsNothing);expect(editorSurface,findsOneWidget);
    if(ready){
      await tester.tap(find.text('Done'));await tester.pumpAndSettle();
      await tester.runAsync(()=>precacheImage(tester.widget<Image>(proof).image,tester.element(proof)));
      await tester.pumpAndSettle();
    }
    // Finish the debounced save so the Home request has one authoritative
    // saved revision and native release must wait for the last editor frame.
    await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
    final priorRenders=renders,priorReads=lists,priorSettings=settingsReads,priorRecipe=lastRecipe;
    Future<Uint8List> pixels(Rect rect)async=>(await tester.runAsync(()async{
      final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final image=await layer.toImage(rect);
      try{return (await image.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();}
      finally{image.dispose();}
    }))!;
    Future<Uint8List> pixel(Offset p)=>pixels(p&const Size(1,1));
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_RETURN_CAPTURE'];
      if(dir==null||!fromRecent||ready)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&viewport);
        try{await File('$dir/${desktop?'windows-${viewport.width.toInt()}-${mode}-${reduced}-':''}${light?'light':'dark'}-$phase.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    final editorPoint=tester.getRect(proof).center;
    expect(await pixel(editorPoint),[255,0,0,255]);
    returning=true;
    await tester.tap(find.descendant(of:find.byType(AppBar),matching:find.byTooltip('Home')));await tester.pump();await tester.pump();
    await tester.pump(const Duration(milliseconds:150));
    expect(home,findsNothing,reason:'Never reveal a stale Home list while the actual saved index is still pending');
    expect(proof,findsOneWidget);expect(await pixel(editorPoint),[255,0,0,255]);
    expect(lists,priorReads+1);expect(releases,0);
    index.complete([row('new',1700000010000),...rows]);await tester.pump();await tester.pump();
    expect(home,findsNothing,reason:'Wait for the fresh Settings and tags before exposing Home');
    expect(settingsReads,priorSettings+1);
    expect(await pixel(editorPoint),[255,0,0,255],reason:'Keep the outgoing artwork painted while reading Home data');
    settings.complete(prefs);await tester.pump();
    if(desktop){
      for(int i=0;i<8&&home.evaluate().isEmpty;i++)await tester.pump();
      expect(home,findsOneWidget);
      for(final id in ['a','b'])expect(tileImage(id),findsOneWidget,
        reason:'An unchanged cached project must paint on the first revealed Home frame');
      expect(tileImage('new'),findsNothing,reason:'A genuinely new pending thumbnail can load independently');
    }
    await tester.pump();
    final animate=mode=='Full'&&!reduced;
    expect(homeSurface,findsOneWidget);expect(home,findsOneWidget);
    expect(find.text('3 projects'),findsOneWidget);
    expect(find.byKey(const ValueKey('home-open-project-new')),findsOneWidget);
    expect(Theme.of(tester.element(choose)).colorScheme.primary,normal);
    expect(choose.hitTestable(),findsNothing,reason:'Home is visually ready but locked until the return settles');
    Uint8List? firstExposedHome;
    final exposed=Rect.fromLTWH(0,0,150,viewport.height-104);
    if(animate){
      expect(editorSurface,findsOneWidget);expect(proof,findsOneWidget);
      double dx()=>tester.widget<FractionalTranslation>(entrance).translation.dx;
      expect(dx(),closeTo(0,.01));
      expect(await pixel(editorPoint),[255,0,0,255]);
      expect(releases,0);await capture('start');
      await tester.pump(const Duration(milliseconds:45));
      expect(dx(),greaterThan(0));expect(dx(),lessThan(1));
      expect(releases,0);
      expect(dx()*viewport.width,greaterThan(150));
      firstExposedHome=await pixels(exposed);
      await capture('moving');
      final beforeStall=dx();await tester.pump(const Duration(milliseconds:500));
      expect(dx(),greaterThan(beforeStall));expect(dx(),lessThan(1),reason:'A slow frame must not skip the entire return');
      expect(releases,0);
    }
    await tester.pumpAndSettle();
    expect(editorSurface,findsNothing);expect(proof,findsNothing);
    expect(homeSurface,findsOneWidget);expect(releases,1);
    final homeState=tester.element(home),homeChrome=await pixels(Rect.fromLTWH(0,0,viewport.width,360));
    await capture('release-pending');
    expect(choose.hitTestable(),findsNothing);
    release.complete(true);await tester.pumpAndSettle();
    returning=false;
    expect(tester.element(home),same(homeState),reason:'Do not rebuild the entire Home surface after releasing editor memory');
    await capture('settled');
    expect(await pixels(Rect.fromLTWH(0,0,viewport.width,360)),homeChrome,reason:'Home chrome must not flash between disabled and enabled palettes');
    if(firstExposedHome!=null)expect(await pixels(exposed),firstExposedHome,reason:'The exposed Home pixels, including artwork and accent, must be identical after settling');
    expect(choose.hitTestable(),findsOneWidget);
    if(desktop){
      expect(thumbReads,{'a':1,'b':1,'new':1});
      newThumb.complete(png);
      for(int i=0;i<12&&tileImage('new').evaluate().isEmpty;i++)await tester.pump();
      expect(tileImage('new'),findsOneWidget);
      await tester.runAsync(()=>precacheImage(tester.widget<Image>(tileImage('new')).image,tester.element(tileImage('new'))));
      await tester.pumpAndSettle();
      expect(thumbReads,{'a':1,'b':1,'new':1});
    }
    expect(renders,priorRenders);expect(lastRecipe,priorRecipe);if(desktop)expect(opens,1);expect(lists,priorReads+1);expect(settingsReads,priorSettings+1);expect(saves,greaterThan(0));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    if(desktop)debugDefaultTargetPlatformOverride=null;
  });
}
