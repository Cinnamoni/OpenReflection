// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  for(final release in [false,true]){
    testWidgets('Backgrounding saves a bounded Fill crop '+(release?'during snap-back':'while the gesture is held'),(tester)async{
      tester.view.physicalSize=const Size(360,740);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
      final png=onePixelPng();
      final calls=<MethodCall>[];
      final saves=<Map>[];
      Map last={};
      String? savedId;
      String? savedState;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call);
        switch(call.method){
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper'};
          case 'projects':return savedId==null?[]:[[savedId,1700000000000,png]];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'draft':return {'texture':22};
          case 'render':last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
          case 'saveProject':
            final record=Map.of(call.arguments as Map);
            saves.add(record);savedId=record['id'];savedState=record['state'];return true;
          case 'openProject':return savedState;
          case 'releaseSource':return true;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
      await tester.tap(find.text('Fill'));await tester.pumpAndSettle();
      expect(last['fill'],1);
      // At this aspect ratio, Fill allows 40 pixels of horizontal travel and
      // none vertically. Deliberately drag far past both bounds.
      final texture=find.byType(Texture).first;
      final finger=await tester.startGesture(tester.getCenter(texture),pointer:5);
      await finger.moveBy(const Offset(25,25));
      await tester.pump(const Duration(milliseconds:16));
      await finger.moveBy(const Offset(75,65));
      await tester.pump(const Duration(milliseconds:16));
      if(release){
        await finger.up();
        await tester.pump(const Duration(milliseconds:16));
      }
      final saveCount=saves.length;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      // The state at the background checkpoint must already be usable if
      // Android kills the process before another gesture or render completes.
      expect(saves.length,greaterThan(saveCount));
      final crop=Map<String,num>.from(jsonDecode(saves.last['state'])['edit']);
      final bounded=app.fillBounds([77,800,1000],crop);
      expect(crop['fill'],1);
      expect(crop['zoom'],bounded.zoom);
      expect(crop['x'],closeTo(bounded.position.dx,.00001));
      expect(crop['y'],closeTo(bounded.position.dy,.00001));
      expect(crop['x'],closeTo(40,.001));
      expect(crop['y'],closeTo(0,.001));
      final savedBeforeResume=savedState;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      if(!release)await finger.up();
      await tester.pumpAndSettle();
      expect(last['x'],closeTo(crop['x']!, .001));
      expect(last['y'],closeTo(crop['y']!, .001));
      expect(savedState,savedBeforeResume);
      await tester.tap(find.byTooltip('Home'));await tester.pumpAndSettle();
      expect(calls.where((c)=>c.method=='releaseSource').length,1);
      // Reopen the same saved project; nothing should move or be re-clamped.
      await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
      expect(last['x'],closeTo(crop['x']!,.00001));
      expect(last['y'],closeTo(crop['y']!,.00001));
      expect(tester.takeException(),isNull);
    });
  }
}
