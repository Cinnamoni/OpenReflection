// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final desktop in [false,true])
  testWidgets('Corrupt comparison PNGs do not poison pin or its retries ($desktop)',(tester)async{
    if(desktop)debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=desktop?const Size(980,680):const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    // Preserve the real PNG signature and IHDR but omit image data.
    final corrupt=Uint8List.fromList(png.sublist(0,33));
    final damaged=Uint8List.fromList(png)..[45]^=0x40; // corrupt IDAT, intact chunk lengths
    int snapshots=0,pins=0;
    String? savedId,savedState;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':return savedId==null?[]:[[savedId,1700000000000,png,100,1]];
        case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'draft':return {'texture':22};
        case 'render':last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'snapshot':
          snapshots++;
          return snapshots==1?corrupt:snapshots==3?damaged:png;
        case 'inkProof':
          pins++;
          return pins==1?damaged:pins==2?corrupt:png;
        case 'saveProject':
          final record=Map.of(call.arguments as Map);
          savedId=record['id'];savedState=record['state'];return true;
        case 'openProject':return savedState;
        case 'releaseSource':return true;
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> waitDecode()async{
      for(int i=0;i<15;i++){
        await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:10)));
        await tester.pump(const Duration(milliseconds:16));
      }
      await tester.pumpAndSettle();
    }
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    if(desktop){
      // Open Frame from the snapped workspace with its tools rail collapsed.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
    }
    await tap(find.text('Fit'));
    final before=Map.of(last);
    await tap(find.text('Pin A'));await waitDecode();
    expect(find.text('Pin A'),findsOneWidget,reason:'An undecodable proof must not save a new reference');
    expect(find.text('Preview unavailable'),findsOneWidget);
    expect(last,before);expect(snapshots,1);
    expect(jsonDecode(savedState!)['pin'],isNull);
    expect(tester.takeException(),isNull);
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    await tap(find.text('Pin A'));await waitDecode();
    expect(snapshots,2);expect(find.text('Clear A'),findsOneWidget);
    await tap(find.text('Fill'));await tap(find.byTooltip('Home'));
    expect(jsonDecode(savedState!)['pin'],isNotNull);
    await tap(find.byKey(const ValueKey('home-continue-project')));await waitDecode();
    expect(pins,1);expect(find.text('Clear A'),findsOneWidget);
    expect(tester.takeException(),isNull,reason:'Corrupt restored proof must leave the recipe editable');
    final current=Map.of(last),compare=find.widgetWithText(AppBar,'Compare');
    await tap(find.text('A/B'));await waitDecode();
    expect(pins,2);expect(compare,findsNothing);
    expect(find.text('Preview unavailable'),findsOneWidget);
    expect(last,current);expect(snapshots,2);
    expect(jsonDecode(savedState!)['pin'],isNotNull);
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    await tap(find.text('A/B'));await waitDecode();
    expect(pins,3);expect(snapshots,3);expect(compare,findsNothing);
    expect(find.text('Preview unavailable'),findsOneWidget);expect(last,current);
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    await tap(find.text('A/B'));await waitDecode();
    expect(pins,3);expect(snapshots,4);expect(compare,findsOneWidget);
    await tap(find.text('Use A'));await waitDecode();
    expect(last['fill'],0);expect(compare,findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
