// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced,power,large,contrast,desktop) in [
    ('Full',false,false,false,false,false),('Full',false,true,true,false,false),
    ('Full',true,false,false,false,false),('Off',false,false,false,false,false),
    ('Minimal',false,false,false,false,false),('Adaptive',false,false,false,false,false),
    ('Adaptive',false,true,false,false,false),('Full',false,false,false,true,false),
    ('Full',false,false,false,false,true),
  ])testWidgets('Ready confirmation keeps artwork fixed and reveals only secondary controls ($mode,$reduced,$power,$large,$contrast,$desktop)',(tester)async{
    if(desktop){debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);}
    tester.view.physicalSize=desktop?const Size(980,660):large?const Size(360,780):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final png=onePixelPng();
    Map last={};int renders=0,drafts=0;String? savedId,savedState;
    final writes=<Map>[];Completer<bool>? gate;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark',
          'animationMode':mode,'highContrast':contrast,if(power)'renderBudget':'Power saving',
          if(power)'constrained':true,if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'draft':drafts++;return {'texture':22};
        case 'snapshot':return png;
        case 'saveProject':
          final record=Map.of(call.arguments as Map);writes.add(record);
          if(gate!=null&&!await gate!.future)return false;
          savedId=record['id'];savedState=record['state'];return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
    if(desktop){
      // Open Frame from the snapped workspace with its tools rail collapsed.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
    }
    final id=savedId;
    // Change the current crop but don't wait for the debounce write.
    await tester.tap(find.text('Fill'));await tester.pump();
    await tester.pump(const Duration(milliseconds:150));await tester.pump();
    final before=Map.of(last),r=renders,d=drafts;
    expect(before['fill'],1);
    final done=large?find.byTooltip('Done'):find.widgetWithText(TextButton,'Done');
    final send=find.byKey(const ValueKey('gallery-send'));
    final controls=find.byKey(const ValueKey('ready-controls-reveal'));
    final proof=find.byWidgetPredicate((w)=>w is Texture&&w.textureId==33);
    final artScale=find.byKey(const ValueKey('editor-artwork-scale'));
    double scale()=>tester.widget<Transform>(artScale).transform.entry(0,0);
    double opacity()=>controls.evaluate().isEmpty?1:tester.widget<Opacity>(controls).opacity;
    final animate=!reduced&&!contrast&&(mode=='Full'||mode=='Adaptive'&&!power);
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_READY_CAPTURE'];
      if(dir==null||mode!='Full'||reduced||contrast||desktop)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${large?'light':'dark'}-$phase.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    gate=Completer<bool>();
    await tester.tap(done);await tester.pump();
    expect(send,findsNothing,reason:'No Ready animation while save acknowledgement is outstanding');
    expect(controls,findsNothing);
    expect(find.text('Saving…'),findsOneWidget);
    gate!.complete(true);gate=null;
    await tester.pump();await tester.pump();
    expect(send.hitTestable(),findsOneWidget);
    expect(find.text('Edit'),findsOneWidget);
    expect(proof,findsOneWidget);
    final rect=tester.getRect(proof),buttonRect=tester.getRect(send),first=opacity();
    print('READY ARRIVAL $mode reduced=$reduced power=$power contrast=$contrast scale=${scale()} opacity=$first');
    await capture('first');
    expect(scale(),1,reason:'After Done, the prepared image must not start smaller and grow again');
    expect(first,animate?closeTo(.72,.015):1);
    await tester.pump(const Duration(milliseconds:45));
    if(animate)expect(opacity(),inExclusiveRange(.72,1));else expect(opacity(),1);
    expect(tester.getRect(proof),rect);expect(tester.getRect(send),buttonRect);
    expect(scale(),1);expect(send.hitTestable(),findsOneWidget);
    await capture('middle');
    await tester.pumpAndSettle();
    expect(opacity(),1);expect(tester.getRect(proof),rect);expect(tester.getRect(send),buttonRect);
    expect(renders,r);expect(drafts,d);expect(last,before);
    expect(savedId,id);expect(jsonDecode(savedState!)['edit']['fill'],1);
    await capture('settled');
    // Change viewport and return from Settings without replaying arrival.
    tester.view.physicalSize=desktop?const Size(820,620):const Size(640,500);
    await tester.pump();expect(opacity(),1,reason:'Resize must not replay the Ready entrance');
    await tester.pumpAndSettle();
    if(mode=='Full'&&!reduced&&!contrast&&!desktop){
      final settings=find.text('Settings');
      await tester.ensureVisible(settings);await tester.pumpAndSettle();
      await tester.tap(settings);await tester.pumpAndSettle();
      expect(find.byType(app.Workspace),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pump();
      await tester.pump(const Duration(milliseconds:180));
      expect(opacity(),1,reason:'Returning from Settings must not replay this arrival');
      await tester.pumpAndSettle();expect(send.hitTestable(),findsOneWidget);
    }
    final edit=find.text('Edit');
    await tester.ensureVisible(edit);await tester.pumpAndSettle();
    await tester.tap(edit);await tester.pumpAndSettle();
    expect(send,findsNothing);expect(controls,findsNothing);
    expect(last,before);
    await tester.tap(find.widgetWithText(TextButton,'Done'));await tester.pump();await tester.pump();
    // A genuine new Done may reveal again, but never delay its action.
    expect(send.hitTestable(),findsOneWidget);
    expect(opacity(),animate?closeTo(.72,.015):1);
    if(animate&&find.text('Edit').hitTestable().evaluate().isNotEmpty){
      await tester.tap(find.text('Edit'));await tester.pumpAndSettle();
      expect(send,findsNothing);expect(controls,findsNothing);
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());if(desktop)debugDefaultTargetPlatformOverride=null;
  });
}
