// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  setUp(()=>app.selectAppLanguage('en'));
  testWidgets('Windows storage location changes require explicit confirmation and schedule only',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final schedules=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'desktopStorageInfo':return {'workspace':'C:/current','cache':'C:/current/cache','portable':false,'status':'','recoveryStatus':'Interrupted workspace writes need review. Existing files and recovery data were retained.'};
        case 'chooseFolder':return 'D:/new';
        case 'desktopScheduleStorage':schedules.add(Map.of(call.arguments as Map));return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(home:app.Workspace(null,null,initialCategory:'library')));
    await tester.pumpAndSettle();
    Future<void> choose()async{
      await tester.ensureVisible(find.text('Desktop storage locations'));await tester.pumpAndSettle();
      await tester.tap(find.text('Desktop storage locations'));await tester.pumpAndSettle();
      expect(find.text('Interrupted workspace writes need review. Existing files and recovery data were retained.'),findsOneWidget);
      await tester.tap(find.text('Copy workspace to another folder'));await tester.pumpAndSettle();
    }
    await choose();expect(schedules,isEmpty);
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(schedules,isEmpty);
    await choose();
    await tester.tap(find.text('Apply on restart'));await tester.pumpAndSettle();
    expect(schedules,[{'mode':'workspace','parent':'D:/new'}]);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
  for(final desktop in [true,false]){
    testWidgets('Recovery warning is shown once on Windows startup ($desktop)',(tester)async{
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      tester.view.physicalSize=desktop?const Size(1280,850):const Size(393,851);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      const warning='Interrupted workspace writes need review. Existing files and recovery data were retained.';
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,'Dither':['Profile default'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','desktopRecoveryStatus':warning};
          case 'projects':case 'list':return [];
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      expect(find.text(warning),desktop?findsOneWidget:findsNothing);
      await tester.pump(const Duration(seconds:6));await tester.pumpAndSettle();
      expect(find.text(warning),findsNothing);
      expect(find.text('Choose photo'),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }

}
