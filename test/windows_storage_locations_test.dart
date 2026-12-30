// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    var failPicker=true;
    String? selectedFolder='D:/new';
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'desktopStorageInfo':return {'workspace':'C:/current','cache':'C:/current/cache','portable':false,'status':'','recoveryStatus':'Interrupted workspace writes need review. Existing files and recovery data were retained.'};
        case 'chooseFolder':
          if(failPicker)throw PlatformException(code:'file_dialog',message:'Folder picker unavailable');
          return selectedFolder;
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
    // A native dialog error must return to the storage settings, not leak an
    // unhandled asynchronous exception or offer to schedule a move.
    await choose();
    expect(tester.takeException(),isNull);
    expect(find.textContaining('Folder picker unavailable'),findsOneWidget);
    expect(find.text('Apply on restart'),findsNothing);
    expect(schedules,isEmpty);
    await tester.pump(const Duration(seconds:6));await tester.pumpAndSettle();
    failPicker=false;selectedFolder=null;
    await choose();expect(schedules,isEmpty);
    expect(find.text('Apply on restart'),findsNothing);
    expect(tester.takeException(),isNull);
    selectedFolder='D:/new';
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
  for(final lang in ['en','ar'])testWidgets('Storage location paths align and stack without changes ($lang)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(lang);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1280,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final calls=<String>[];
    const workspace='C:/Users/Photo editor/Documents/OpenReflection/Workspace';
    const cache='D:/OpenReflection/cache/large previews';
    const destination='E:/Portable workspace/OpenReflection';
    const warning='Interrupted workspace writes need review. Existing files and recovery data were retained.';
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'desktopStorageInfo':return {'workspace':workspace,'cache':cache,'portable':true,
          'pending':'workspace','destination':destination,'recoveryStatus':warning};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:lang=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null,initialCategory:'library')));
    await tester.pumpAndSettle();
    final entry=find.widgetWithText(ListTile,app.tr('Desktop storage locations'));
    await tester.ensureVisible(entry);await tester.tap(entry);await tester.pumpAndSettle();
    Finder label(String id)=>find.byKey(ValueKey('windows-storage-label-$id'));
    Finder path(String id)=>find.byKey(ValueKey('windows-storage-path-$id'));
    final rows=['workspace','cache','pending'];
    for(final id in rows){
      final a=tester.getRect(label(id)),b=tester.getRect(path(id));
      expect(a.top,closeTo(b.top,1));
      if(lang=='ar')expect(a.left-b.right,closeTo(12,1));
      else expect(b.left-a.right,closeTo(12,1));
      expect(tester.widget<SelectableText>(path(id)).textDirection,TextDirection.ltr);
    }
    expect(tester.widget<SelectableText>(path('workspace')).data,workspace);
    expect(tester.widget<SelectableText>(path('cache')).data,cache);
    expect(tester.widget<SelectableText>(path('pending')).data,destination);
    expect(find.text(app.tr(warning)),findsOneWidget);
    expect(find.text(app.tr('Portable mode active')),findsOneWidget);
    for(final id in ['cache','portable']){
      final tile=tester.widget<ListTile>(find.byKey(ValueKey('windows-storage-action-$id')));
      expect(tile.enabled,isFalse);expect(tile.onTap,isNull);
    }
    tester.view.physicalSize=const Size(560,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    for(final id in rows){
      await tester.ensureVisible(label(id));await tester.pumpAndSettle();
      expect(tester.getRect(path(id)).top,greaterThan(tester.getRect(label(id)).bottom));
    }
    final close=find.widgetWithText(TextButton,app.tr('Close'));
    await tester.ensureVisible(close);await tester.pumpAndSettle();
    expect(close.hitTestable(),findsOneWidget);await tester.tap(close);await tester.pumpAndSettle();
    expect(find.byType(AlertDialog),findsNothing);
    expect(calls.where((method)=>['chooseFolder','desktopScheduleStorage','desktopCancelStorage'].contains(method)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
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
