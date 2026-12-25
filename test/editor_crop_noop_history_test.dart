// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});

  for(final (noChange,reduced,home) in [(true,false,false),(false,false,false),(true,true,false),(true,false,true)])
  testWidgets('A settled Fill crop preserves redo only if unchanged ($noChange, reduced=$reduced, Home=$home)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final png=onePixelPng();
    Map last={};String? savedId,savedState;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
          'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':return savedId==null?[]:[[savedId,1700000000000,png]];
        case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,noChange?1200:800,noChange?1600:1000,1];
        case 'optionPreview':case 'snapshot':return png;
        case 'render':last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'saveProject':
          final row=call.arguments as Map;savedId=row['id'];savedState=row['state'];return true;
        case 'openProject':return savedState;
        case 'releaseSource':return true;
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Fill'));
    await tap(find.text('Adjust'));
    await tap(find.byTooltip('Brightness +1'));
    expect(last['Brightness'],1);
    await tap(find.byTooltip('Undo'));
    expect(last['Brightness'],0);
    await tap(find.text('Frame'));
    final before=Map.of(last);
    expect(find.byTooltip('Redo'),findsOneWidget);
    final photo=find.byType(Texture).first;
    final finger=await tester.startGesture(tester.getCenter(photo),pointer:5);
    await finger.moveBy(const Offset(25,25));await tester.pump(const Duration(milliseconds:16));
    await finger.moveBy(const Offset(50,50));await tester.pump(const Duration(milliseconds:16));
    if(home){
      await tester.tap(find.byTooltip('Home'),pointer:6);await tester.pump();
      await finger.up();await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
      final saved=jsonDecode(savedState!);
      expect(saved['future'],hasLength(1));
      expect(saved['past'],hasLength(1));
      await tap(find.byKey(const ValueKey('home-continue-project')));
    }else{await finger.up();await tester.pumpAndSettle();}
    if(noChange){
      expect(last,before);
      expect(find.byTooltip('Redo'),findsOneWidget,reason:'A crop which snapped back to the original geometry is not an edit');
      await tap(find.byTooltip('Redo'));expect(last['Brightness'],1);
      await tap(find.byTooltip('Undo'));expect(last,before);
      // Undo again should remove Fill, not consume a duplicate crop entry.
      await tap(find.byTooltip('Undo'));expect(last['fill'],0);
    }else{
      expect(last['x'],isNot(before['x']));
      expect(find.byTooltip('Redo'),findsNothing);
      await tap(find.byTooltip('Undo'));expect(last,before);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
