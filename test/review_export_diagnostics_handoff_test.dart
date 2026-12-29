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
  for(final (mode,reduced,power,large,desktop) in [
    ('Full',false,false,false,false),('Full',false,true,true,false),
    ('Full',true,false,false,false),('Off',false,false,false,false),
    ('Minimal',false,false,false,false),('Adaptive',false,false,false,false),
    ('Adaptive',false,true,false,false),('Full',false,false,false,true),
  ])testWidgets('Review menu leaves before export or diagnostics ($mode,$reduced,$power,$large,$desktop)',(tester)async{
    if(desktop){debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);}
    tester.view.physicalSize=desktop?const Size(980,660):large?const Size(360,780):const Size(390,844);
    tester.view.devicePixelRatio=1;tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final exporting=Completer<bool>();
    int sends=0,exports=0,favourites=0,libraryChanges=0;
    const log='Diagnostic fixture: session accepted';
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':'skipper','appearance':large?'Light':'Dark',
          'animationMode':mode,if(power)'renderBudget':'Power saving',
          if(power)'constrained':true,if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'send':sends++;return {'busy':false,'accepted':true,'percent':100,'text':'Your frame is refreshing.','log':log};
        case 'export':exports++;expect(call.arguments,false);return exporting.future;
        case 'star':favourites++;expect(call.arguments,false);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.appearance.value=large?'Light':'Dark';
    await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner:false,theme:app.studioTheme(large?Brightness.light:Brightness.dark),
      home:app.Review(onePixelPng(),'Review photo',extra:false,onLibraryChanged:()=>libraryChanges++)));
    await tester.pumpAndSettle();
    final primary=find.byKey(const ValueKey('transfer-primary')),menu=find.byType(PopupMenuButton<String>);
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);await tester.tap(f.last);await tester.pumpAndSettle();
    }
    Future<ModalRoute<dynamic>> menuRoute(String label)async{
      await tap(menu);final item=find.text(label);
      await tester.ensureVisible(item);await tester.pumpAndSettle();
      return ModalRoute.of(tester.element(item))!;
    }
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_REVIEW_CAPTURE'];
      if(dir==null||mode!='Full'||reduced||desktop)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${large?'light':'dark'}-$phase.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    final animate=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power);
    if(!desktop){
      await tap(primary);expect(sends,1);expect(find.text('Photo sent'),findsOneWidget);
      final sheet=find.byType(BottomSheet,skipOffstage:false);
      final popup=await menuRoute('Transfer diagnostics');
      var menuClosed=false;popup.completed.then((_)=>menuClosed=true);
      await capture('popup');
      await tester.tap(find.text('Transfer diagnostics'));await tester.pump();
      bool overlap=false;
      for(int i=0;i<35;i++){
        if(!menuClosed&&sheet.evaluate().isNotEmpty)overlap=true;
        if(i==3)await capture('handoff');
        if(menuClosed&&sheet.evaluate().isNotEmpty)break;
        await tester.pump(const Duration(milliseconds:10));
      }
      print('REVIEW DIAGNOSTICS $mode reduced=$reduced popup=${popup.transitionDuration} overlap=$overlap');
      expect(overlap,isFalse,reason:'Diagnostics must not mount over the exiting popup');
      expect(menuClosed,isTrue);await tester.pumpAndSettle();
      expect(sheet,findsOneWidget);
      expect(find.byWidgetPredicate((w)=>w is SelectableText&&(w.data??'').contains(log)),findsOneWidget);
      expect(popup.transitionDuration,animate?const Duration(milliseconds:140):Duration.zero);
      final diagnostics=ModalRoute.of(tester.element(sheet))!;
      final controller=tester.widget<BottomSheet>(sheet).animationController!;
      expect(controller.duration,animate?const Duration(milliseconds:180):Duration.zero);
      expect(controller.reverseDuration,animate?const Duration(milliseconds:140):Duration.zero);
      await capture('sheet');
      bool diagnosticsClosed=false;diagnostics.completed.then((_)=>diagnosticsClosed=true);
      await tester.binding.handlePopRoute();await tester.pump();
      for(int i=0;!diagnosticsClosed&&i<35;i++){
        expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isFalse);
        await tester.pump(const Duration(milliseconds:10));
      }
      expect(diagnosticsClosed,isTrue);await tester.pumpAndSettle();
      expect(sheet,findsNothing);expect(find.text('Done'),findsOneWidget);
      expect(sends,1);
    }
    final popup=await menuRoute('Export PNG');var menuClosed=false;popup.completed.then((_)=>menuClosed=true);
    await tester.tap(find.text('Export PNG'));await tester.pump();
    bool nativeOverlap=false;
    for(int i=0;i<35;i++){
      if(!menuClosed&&exports>0)nativeOverlap=true;
      if(menuClosed&&exports>0)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    print('REVIEW EXPORT $mode reduced=$reduced desktop=$desktop overlap=$nativeOverlap');
    expect(nativeOverlap,isFalse,reason:'The native chooser must not start over the exiting popup');
    expect(menuClosed,isTrue);expect(exports,1);
    expect(popup.transitionDuration,animate?const Duration(milliseconds:140):Duration.zero);
    expect(tester.widget<FilledButton>(primary).onPressed,isNull);
    expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isFalse);
    exporting.complete(false);await tester.pumpAndSettle();
    expect(find.text('PNG exported'),findsNothing);expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isTrue);
    if(animate){
      final label=desktop?'Export PNG':'Transfer diagnostics';
      await menuRoute(label);await tester.tap(find.text(label));await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpAndSettle();
      expect(find.byType(BottomSheet),findsNothing);expect(exports,1);
      expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isTrue);
    }
    await menuRoute('Save to Favourites');await tap(find.text('Save to Favourites'));
    expect(favourites,1);expect(libraryChanges,desktop?1:2);
    expect(sends,desktop?0:1);expect(exports,1);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    if(desktop)debugDefaultTargetPlatformOverride=null;
  });
}
