// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final stale in [false,true]){
    testWidgets('Restored A/B preview failure belongs to its current editor request (stale=$stale)',(tester)async{
      tester.view.physicalSize=const Size(360,740);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      final pending=Completer<Uint8List?>();
      String? savedId,savedState;
      int pins=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper'};
          case 'projects':return savedId==null?[]:[[savedId,1700000000000,png]];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'draft':return {'texture':22};
          case 'render':last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
          case 'snapshot':return png;
          case 'inkProof':
            pins++;
            if(pins==1)return null;
            if(pins==2)return pending.future;
            return png;
          case 'saveProject':
            final record=Map.of(call.arguments as Map);
            savedId=record['id'];savedState=record['state'];return true;
          case 'openProject':return savedState;
          case 'releaseSource':return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text('Fit'));
      await tap(find.text('Pin A'));
      await tap(find.text('Fill'));
      await tap(find.byTooltip('Home'));
      expect(jsonDecode(savedState!)['pin'],isNotNull);
      await tap(find.byKey(const ValueKey('home-continue-project')));
      expect(pins,1);
      final before=Map.of(last);
      await tap(find.text('A/B'));
      expect(pins,2);
      if(stale){
        await tap(find.byTooltip('Tools'));
        expect(find.text('History'),findsOneWidget);
      }
      pending.complete(null);
      await tester.pumpAndSettle();
      if(stale){
        expect(find.text('History'),findsOneWidget);
        expect(find.text('Preview unavailable',skipOffstage:false),findsNothing);
        await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      }else{
        expect(find.text('Preview unavailable'),findsOneWidget);
        await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      }
      expect(last,before);
      expect(find.text('Clear A'),findsOneWidget);
      await tap(find.text('A/B'));
      expect(pins,3);
      expect(find.widgetWithText(AppBar,'Compare'),findsOneWidget);
      await tap(find.text('Use A'));
      expect(last['fill'],0);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
