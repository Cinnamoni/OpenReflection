// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (stale,background,success) in [(false,null,false),(true,null,false),(false,AppLifecycleState.inactive,false),(false,AppLifecycleState.paused,false),(false,AppLifecycleState.inactive,true),(false,AppLifecycleState.paused,true)]){
    testWidgets('First Pin A capture belongs to the editor (stale=$stale, background=$background, success=$success)',(tester)async{
      tester.view.physicalSize=const Size(360,740);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
      final png=onePixelPng();
      final pending=Completer<Uint8List?>();
      int snapshots=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000];
          case 'draft':return {'texture':22};
          case 'render':return {'texture':33,'thumb':png};
          case 'snapshot':
            snapshots++;
            return snapshots==1?pending.future:png;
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
      await tap(find.text('Pin A'));
      expect(snapshots,1);
      if(stale){
        await tap(find.byTooltip('Tools'));
        expect(find.text('History'),findsOneWidget);
      }
      if(background!=null)tester.binding.handleAppLifecycleStateChanged(background);
      pending.complete(success?png:Uint8List(0));
      await tester.pumpAndSettle();
      if(stale){
        expect(find.text('History'),findsOneWidget);
        expect(find.text('Preview unavailable',skipOffstage:false),findsNothing);
        await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      }else if(background!=null){
        expect(find.text('Preview unavailable',skipOffstage:false),findsNothing);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpAndSettle();
        expect(find.text('Preview unavailable'),findsNothing);
      }else{
        expect(find.text('Preview unavailable'),findsOneWidget);
        await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      }
      if(!success){
        expect(find.text('Pin A'),findsOneWidget);
        await tap(find.text('Pin A'));
      }
      expect(snapshots,success?1:2);
      expect(find.text('Clear A'),findsOneWidget);
      await tap(find.text('Clear A'));
      expect(find.text('Pin A'),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
    testWidgets('Repeated Pin A taps cannot re-pin a cleared reference',(tester)async{
      tester.view.physicalSize=const Size(360,740);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      final pending=Completer<Uint8List?>();
      final duplicate=Completer<Uint8List?>();
      int snapshots=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000];
          case 'draft':return {'texture':22};
          case 'render':return {'texture':33,'thumb':png};
          case 'snapshot':
            snapshots++;
            return snapshots==1?pending.future:duplicate.future;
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
      await tap(find.text('Pin A'));
      expect(snapshots,1);
      await tap(find.text('Pin A'));
      pending.complete(png);
      await tester.pumpAndSettle();
      expect(find.text('Clear A'),findsOneWidget);
      await tap(find.text('Clear A'));
      duplicate.complete(png);
      await tester.pumpAndSettle();
      expect(find.text('Pin A'),findsOneWidget);
      expect(snapshots,1);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

}
