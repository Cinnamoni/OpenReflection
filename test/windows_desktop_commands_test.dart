// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'support/image_fixture.dart';

void _noop(){}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('desktop commands search and filtered inclusive range',(){
    const command=app.DesktopCommand('a','Image','Reset inspection zoom');
    expect(command.matches('IMAGE zoom'),true);
    expect(command.matches('export'),false);
    expect(app.desktopSelectionRange(['a','b','c','d'],'d','b'),['b','c','d']);
    expect(app.desktopSelectionRange(['a','b','c'],'hidden','c'),['c']);
    expect(app.desktopSelectionRange(['a','b'],'a','missing'),isEmpty);
  });
  test('recent commands are unique, bounded, and filter disabled entries',(){
    final recent=app.DesktopCommandHistory();
    recent.record('palette');
    expect(recent.ids,isEmpty);
    for(var i=0;i<12;i++)recent.record('command-$i');
    expect(recent.ids.length,app.DesktopCommandHistory.limit);
    expect(recent.ids.first,'command-11');
    expect(recent.ids.last,'command-4');
    recent.record('command-7');
    expect(recent.ids.first,'command-7');
    expect(recent.ids.where((id)=>id=='command-7').length,1);
    final visible=recent.available([
      const app.DesktopCommand('command-7','File','Enabled',run:_noop),
      const app.DesktopCommand('command-11','File','Disabled'),
    ]);
    expect(visible.map((command)=>command.id).toList(),['command-7']);
  });
  test('persisted recent history sanitizes IDs and keeps current commands first',(){
    final recent=app.DesktopCommandHistory();
    recent.record('open');recent.record('grid');
    recent.restore(['open','retired','copy',42,'palette','undo','copy','redo','help','settings','tools','focus'],
      ['open','grid','copy','palette','undo','redo','help','settings','tools','focus']);
    expect(recent.ids,['grid','open','copy','undo','redo','help','settings','tools']);
    recent.restore({'invalid':'format'},['focus']);
    expect(recent.ids.length,8);
    expect(recent.available([
      const app.DesktopCommand('grid','Image','Grid'),
      const app.DesktopCommand('copy','Edit','Copy',run:_noop),
    ]).map((c)=>c.id),['copy']);
  });
  testWidgets('desktop recent commands survive restart and merge an early invocation',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final pending=Completer<String>();
    String? saved;
    final writes=<String>[];
    var reads=0,picks=0;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'pick':picks++;return false;
        case 'desktopRecentCommands':return ++reads==1?pending.future:saved;
        case 'saveDesktopRecentCommands':
          saved=call.arguments as String;writes.add(saved!);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> ctrl(LogicalKeyboardKey key)async{
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }
    Future<void> palette()async{
      await ctrl(LogicalKeyboardKey.keyK);
      expect(find.byType(AlertDialog),findsOneWidget);
      expect(find.byKey(const ValueKey('windows-recent-command-open')),findsOneWidget);
      expect(find.byKey(const ValueKey('windows-recent-command-help')),findsOneWidget);
      expect(find.byKey(const ValueKey('windows-recent-command-grid')),findsNothing);
      expect(find.byKey(const ValueKey('windows-recent-command-retired')),findsNothing);
      await tester.tap(find.widgetWithText(TextButton,'Cancel'));await tester.pumpAndSettle();
    }
    app.main();await tester.pumpAndSettle();
    expect(reads,1);
    await ctrl(LogicalKeyboardKey.keyO);
    expect(picks,1);expect(writes,isEmpty);
    pending.complete(jsonEncode(['help','open','grid','retired','help',42,'palette']));
    await tester.pumpAndSettle();
    expect(writes.length,1);expect(jsonDecode(saved!),['open','help','grid']);
    expect(find.widgetWithText(SubmenuButton,'Recent'),findsOneWidget);
    await palette();
    expect(writes.length,1,reason:'Opening and closing the palette is not a command');
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    app.main();await tester.pumpAndSettle();
    expect(reads,2);await palette();
    expect(writes.length,1,reason:'Restoration must not overwrite history');
    // A malformed preference is ignored and must not block the UI.
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    saved='invalid JSON';app.main();await tester.pumpAndSettle();
    expect(reads,3);expect(find.widgetWithText(SubmenuButton,'Recent'),findsNothing);
    await ctrl(LogicalKeyboardKey.keyO);expect(picks,2);
    expect(jsonDecode(saved!),['open']);
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    app.main();await tester.pumpAndSettle();
    expect(reads,3);expect(writes.length,2);
    expect(find.byKey(const ValueKey('windows-command-menu')),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('desktop keyboard, inspection wheel and command palette preserve edit recipe',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    var picks=0,renders=0;
    Map? last;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'pick':picks++;return true;
        case 'saveProject':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':return png;
        case 'draft':return {'texture':300};
        case 'render':renders++;last=Map.of(call.arguments as Map);
          return {'texture':1200,'thumb':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> ctrl(LogicalKeyboardKey key)async{
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }
    final modeCalls=<bool>[];
    var rejectMode=false;
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      expect(call.method,'setFullscreen');
      final enabled=call.arguments as bool;
      modeCalls.add(enabled);
      if(rejectMode)throw PlatformException(code:'fullscreen');
      return enabled;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    app.main();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('windows-command-menu')),findsOneWidget);
    await ctrl(LogicalKeyboardKey.keyO);
    expect(picks,1);
    expect(renders,greaterThan(0));
    await tester.tap(find.byKey(const ValueKey('windows-section-Looks')));
    await tester.pumpAndSettle();
    final before=Map.of(last!),count=renders;
    final workspace=find.byKey(const ValueKey('windows-editor-workspace'));
    final menu=find.byKey(const ValueKey('windows-command-menu'));
    final exit=find.byKey(const ValueKey('windows-exit-fullscreen'));
    final showControls=find.byKey(const ValueKey('windows-fullscreen-controls'));
    Future<void> press(LogicalKeyboardKey key)async{
      await tester.sendKeyEvent(key);await tester.pumpAndSettle();
    }
    await press(LogicalKeyboardKey.f11);
    expect(modeCalls,[true]);expect(exit,findsOneWidget);
    expect(workspace,findsNothing);expect(menu,findsNothing);
    expect(find.byKey(const ValueKey('auto-preview-pane')),findsOneWidget);
    await tester.tap(showControls);await tester.pumpAndSettle();
    expect(workspace,findsOneWidget);expect(menu,findsOneWidget);
    await press(LogicalKeyboardKey.escape);
    expect(modeCalls,[true,false]);expect(exit,findsNothing);
    expect(workspace,findsOneWidget);
    // A previous focus-only view is restored, not reset to a different layout.
    final focus=find.byKey(const ValueKey('windows-focus-toggle'));
    await tester.tap(focus);await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.f11);await press(LogicalKeyboardKey.f11);
    expect(modeCalls,[true,false,true,false]);expect(workspace,findsNothing);
    expect(menu,findsOneWidget);expect(exit,findsNothing);
    await tester.tap(focus);await tester.pumpAndSettle();
    expect(workspace,findsOneWidget);
    rejectMode=true;
    await press(LogicalKeyboardKey.f11);
    expect(modeCalls,[true,false,true,false,true]);expect(exit,findsNothing);
    expect(workspace,findsOneWidget);expect(last,before);expect(renders,count);
    rejectMode=false;
    final center=tester.getCenter(find.byKey(const ValueKey('auto-preview-pane')));
    await tester.sendEventToBinding(PointerScrollEvent(position:center,scrollDelta:const Offset(0,-500),
      kind:PointerDeviceKind.mouse));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Reset inspection zoom'),findsOneWidget);
    final middle=await tester.startGesture(center,kind:PointerDeviceKind.mouse,buttons:kMiddleMouseButton);
    await middle.moveBy(const Offset(24,15));await middle.up();await tester.pumpAndSettle();
    await ctrl(LogicalKeyboardKey.keyK);
    expect(find.byType(AlertDialog),findsOneWidget);
    await tester.enterText(find.byType(TextField),'reset inspection zoom');
    await tester.pumpAndSettle();
    // Text entry owns its keys; Ctrl+O must not open a second picker.
    await ctrl(LogicalKeyboardKey.keyO);expect(picks,1);
    await tester.tap(find.widgetWithText(ListTile,'Reset inspection zoom'));await tester.pumpAndSettle();
    expect(find.byTooltip('Reset inspection zoom'),findsNothing);
    expect(last,before);expect(renders,count);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}

