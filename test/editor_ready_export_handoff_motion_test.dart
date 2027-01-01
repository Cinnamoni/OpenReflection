// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced,power,large,desktop) in [
    ('Full',false,false,false,false),('Full',false,true,true,false),
    ('Full',true,false,false,false),('Off',false,false,false,false),
    ('Minimal',false,false,false,false),('Adaptive',false,false,false,false),
    ('Adaptive',false,true,false,false),('Full',false,false,false,true),
  ])testWidgets('Ready export hands off one surface at a time ($mode,$reduced,$power,$large,$desktop)',(tester)async{
    if(desktop){debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);}
    tester.view.physicalSize=desktop?const Size(980,660):large?const Size(360,780):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    final png=onePixelPng();
    final pending=Completer<int>(),export=Completer<bool>();
    int batches=0,exports=0,renders=0,drafts=0;
    final dropped=<Map>[];
    Map last={},recipe={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark',
          'animationMode':mode,if(power)'renderBudget':'Power saving',
          if(power)'constrained':true,if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'draft':drafts++;return {'texture':22};
        case 'snapshot':return png;
        case 'saveProject':return true;
        case 'batchZip':batches++;recipe=Map.of(call.arguments as Map);return pending.future;
        case 'batchPaths':dropped.add(Map.of(call.arguments as Map));return 2;
        case 'export':exports++;return export.future;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    if(desktop){
      // Open Frame from the snapped workspace with its tools rail collapsed.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
    }
    await tap(find.text('Fill'));await tester.pumpAndSettle();
    await tap(large?find.byTooltip('Done'):find.widgetWithText(TextButton,'Done'));
    final menu=find.byType(PopupMenuButton<String>);
    final dialog=find.byType(AlertDialog,skipOffstage:false);
    final send=find.byKey(const ValueKey('gallery-send'));
    final before=Map.of(last),r=renders,d=drafts;
    final animate=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power);
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_BATCH_CAPTURE'];
      if(dir==null||mode!='Full'||reduced||desktop)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${large?'light':'dark'}-$phase.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Future<ModalRoute<dynamic>> menuRoute(String label)async{
      await tap(menu);final item=find.text(label);
      await tester.ensureVisible(item);await tester.pumpAndSettle();
      return ModalRoute.of(tester.element(item))!;
    }
    final popup=await menuRoute('Batch export');
    var menuClosed=false;popup.completed.then((_)=>menuClosed=true);
    await capture('popup');
    await tester.tap(find.text('Batch export'));await tester.pump();
    bool overlap=false;
    for(int i=0;i<35;i++){
      if(!menuClosed&&dialog.evaluate().isNotEmpty)overlap=true;
      if(i==3)await capture('handoff');
      if(menuClosed&&dialog.evaluate().isNotEmpty)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    print('BATCH HANDOFF $mode reduced=$reduced popup=${popup.transitionDuration} overlap=$overlap');
    expect(overlap,isFalse,reason:'The confirmation must not mount above the exiting popup');
    expect(menuClosed,isTrue);await tester.pumpAndSettle();
    expect(dialog,findsOneWidget);expect(batches,0);
    expect(popup.transitionDuration,animate?const Duration(milliseconds:140):Duration.zero);
    final confirmation=ModalRoute.of(tester.element(dialog))!;
    expect(confirmation.transitionDuration,animate?greaterThan(Duration.zero):Duration.zero);
    await capture('dialog');
    bool confirmClosed=false;confirmation.completed.then((_)=>confirmClosed=true);
    if(desktop){
      final form=find.byKey(const ValueKey('windows-form-dialog'));
      final cancel=find.byKey(const ValueKey('windows-batch-zip-cancel'));
      final proceed=find.byKey(const ValueKey('windows-batch-zip-continue'));
      expect(form,findsOneWidget);expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
      for(final language in ['en','ar']){
        app.selectAppLanguage(language);
        tester.view.physicalSize=const Size(460,340);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(Directionality.of(tester.element(form)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
        expect(find.byKey(const ValueKey('windows-batch-zip-description')),findsOneWidget);
        for(final button in [cancel,proceed]){
          await tester.ensureVisible(button);await tester.pumpAndSettle();
          expect(button.hitTestable(),findsOneWidget);
          expect(tester.getSize(button).height,greaterThanOrEqualTo(34));
        }
        expect(batches,0);expect(tester.takeException(),isNull);
      }
      app.selectAppLanguage('en');tester.view.physicalSize=const Size(980,660);
      tester.platformDispatcher.textScaleFactorTestValue=1;await tester.pumpAndSettle();
    }
    final choose=find.text('Choose photos');await tester.ensureVisible(choose);await tester.pumpAndSettle();
    await tester.tap(choose);await tester.pump();
    bool nativeOverlap=false;
    for(int i=0;i<30;i++){
      if(!confirmClosed&&batches>0)nativeOverlap=true;
      if(confirmClosed&&batches>0)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    expect(nativeOverlap,isFalse,reason:'Native file selection must wait until the confirmation has fully exited');
    expect(confirmClosed,isTrue);expect(batches,1);expect(recipe['fill'],1);expect(recipe['zoom'],1);
    expect(tester.widget<FilledButton>(send).onPressed,isNull);
    expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isFalse);
    pending.complete(2);await tester.pumpAndSettle();
    expect(find.text('2 PNG · ZIP'),findsOneWidget);
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    final pngPopup=await menuRoute('Export PNG');bool pngClosed=false;pngPopup.completed.then((_)=>pngClosed=true);
    await tester.tap(find.text('Export PNG'));await tester.pump();
    bool pngOverlap=false;
    for(int i=0;i<30;i++){
      if(!pngClosed&&exports>0)pngOverlap=true;
      if(pngClosed&&exports>0)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    expect(pngOverlap,isFalse);expect(pngClosed,isTrue);expect(exports,1);
    export.complete(false);await tester.pumpAndSettle();
    expect(find.text('PNG exported'),findsNothing);
    expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isTrue);
    // Cancel a fresh batch before any file chooser is invoked.
    await menuRoute('Batch export');await tap(find.text('Batch export'));
    await tap(find.text('Cancel'));expect(batches,1);
    if(animate){
      // Losing foreground during the popup exit must not open a stale dialog.
      await menuRoute('Batch export');await tester.tap(find.text('Batch export'));await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpAndSettle();
      expect(dialog,findsNothing);
      expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isTrue);
    }
    if(desktop){
      // Native drag-and-drop already supplied the inputs: make that explicit
      // without reopening a source picker or changing the active photo.
      const paths=[r'C:\Photos\first.png',r'C:\Photos\second.png'];
      await messenger.handlePlatformMessage(WindowsFileActions.picker.name,
        const StandardMethodCodec().encodeMethodCall(const MethodCall('filesDropped',paths)),(_){});
      await tester.pumpAndSettle();
      final dropForm=find.byKey(const ValueKey('windows-form-dialog'));
      final dropRoute=ModalRoute.of(tester.element(dropForm))!;
      var dropExited=false;dropRoute.completed.then((_)=>dropExited=true);
      expect(tester.widget<Text>(find.byKey(const ValueKey('windows-drop-count'))).data,'2 selected');
      expect(tester.widget<SelectableText>(find.byKey(const ValueKey('windows-drop-file-0'))).data,'first.png');
      expect(tester.widget<SelectableText>(find.byKey(const ValueKey('windows-drop-file-1'))).data,'second.png');
      expect(tester.widget<TextButton>(find.byKey(const ValueKey('windows-drop-cancel'))).autofocus,isTrue);
      await tap(find.byKey(const ValueKey('windows-drop-batch')));
      expect(dropExited,isTrue);
      final count=find.byKey(const ValueKey('windows-batch-zip-count'));
      expect(tester.widget<Text>(count).data,'2 selected');
      expect(dropped,isEmpty);
      await tap(find.byKey(const ValueKey('windows-batch-zip-continue')));
      expect(dropped.single['paths'],paths);
      expect(dropped.single['recipe'],recipe);
    }
    expect(last,before);expect(renders,r);expect(drafts,d);
    expect(batches,1);expect(exports,1);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    if(desktop)debugDefaultTargetPlatformOverride=null;
  });
}
