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
  testWidgets('Desktop divider highlights on hover and saves keyboard width',(tester)async{
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    var layout=const app.DesktopWorkspaceLayout();
    var saves=0;
    const empty=SizedBox.shrink();
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(ctx,update)=>
      app.DesktopWorkspaceShell(layout:layout,navigation:empty,inspector:empty,canvas:empty,
        filmstrip:empty,status:empty,onLayoutChanged:(next)=>update(()=>layout=next),
        onLayoutSettled:()=>saves++)))));
    await tester.pumpAndSettle();
    final divider=find.byKey(const ValueKey('windows-navigation-divider'));
    final line=find.descendant(of:divider,matching:find.byType(Container));
    expect(tester.getSize(line).width,1);
    final mouse=await tester.createGesture(kind:PointerDeviceKind.mouse);
    await mouse.addPointer(location:Offset.zero);
    await mouse.moveTo(tester.getCenter(divider));await tester.pumpAndSettle();
    expect(tester.getSize(line).width,3);
    await mouse.removePointer();await tester.pumpAndSettle();
    Focus.of(tester.element(divider)).requestFocus();await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);await tester.pumpAndSettle();
    expect(layout.navigationWidth,198);expect(saves,1);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);await tester.pumpAndSettle();
    expect(layout.navigationWidth,190);expect(saves,2);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);await tester.pumpAndSettle();
    expect(layout.navigationWidth,182);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);await tester.pumpAndSettle();
    expect(layout.navigationWidth,190);expect(saves,4);
  });

  testWidgets('Windows Home menu routes large folders to a confirmed batch without rendering',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    String? queue;
    final sources=List.generate(13,(i)=>'C:/photos/$i.png');
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'chooseImageFolder':return sources;
        case 'chooseFolder':return 'C:/out';
        case 'saveDesktopBatchQueue':queue=call.arguments as String;return true;
        case 'renderBatchItem':fail('Must wait for Start batch');
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.f10);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(PopupMenuItem<String>,'Import image folder'),findsOneWidget);
    expect(find.text('Export PNG'),findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')),buttons:kSecondaryMouseButton);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>,'Import image folder'));await tester.pumpAndSettle();
    expect(queue,isNull);
    await tester.tap(find.widgetWithText(FilledButton,'Choose folder'));await tester.pumpAndSettle();
    final jobs=app.readDesktopBatchQueue(queue);
    expect(jobs.map((row)=>row.source),sources);
    expect(jobs.every((row)=>row.folder=='C:/out'&&row.state=='Queued'),isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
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
    final file=find.widgetWithText(SubmenuButton,'File');
    final position=tester.getCenter(file);
    await tester.sendKeyEvent(LogicalKeyboardKey.f10);await tester.pumpAndSettle();
    expect(find.widgetWithText(MenuItemButton,'Choose photo'),findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
    expect(find.widgetWithText(MenuItemButton,'Choose photo'),findsNothing);
    tester.view.physicalSize=const Size(760,700);await tester.pumpAndSettle();
    expect(tester.getSize(file).height,lessThanOrEqualTo(36));
    await tester.tap(find.byKey(const ValueKey('windows-command-search')));await tester.pumpAndSettle();
    expect(find.byType(app.DesktopCommandPalette),findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton,'Cancel'));await tester.pumpAndSettle();
    tester.view.physicalSize=const Size(1280,800);await tester.pumpAndSettle();
    await ctrl(LogicalKeyboardKey.keyO);
    expect(picks,1);expect(writes,isEmpty);
    pending.complete(jsonEncode(['help','open','grid','retired','help',42,'palette']));
    await tester.pumpAndSettle();
    expect(writes.length,1);expect(jsonDecode(saved!),['open','help','grid']);
    expect(find.widgetWithText(SubmenuButton,'Recent'),findsOneWidget);
    expect(tester.getCenter(file),position);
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
  test('shortcut overlays preserve defaults and reject unsafe or conflicting bindings',(){
    const defaults=[
      app.DesktopCommand('open','File','Choose photo',shortcut:SingleActivator(LogicalKeyboardKey.keyO,control:true),run:_noop),
      app.DesktopCommand('help','Help','Help',shortcut:SingleActivator(LogicalKeyboardKey.f1),run:_noop),
      app.DesktopCommand('palette','Help','Search commands',shortcut:SingleActivator(LogicalKeyboardKey.keyK,control:true),run:_noop),
      app.DesktopCommand('grid','Image','Grid'),
    ];
    expect(app.DesktopShortcutBindings.token(defaults.first.shortcut),'Ctrl+O');
    for(final invalid in ['A','F','Escape','Alt+F4','Ctrl+Alt+E','Shift+A','Ctrl+Unknown']){
      expect(app.DesktopShortcutBindings.valid(invalid),false,reason:invalid);
    }
    expect(app.DesktopShortcutBindings.unique(defaults,{'open':'F1'}),false);
    expect(app.DesktopShortcutBindings.restore({'open':'Ctrl+K'},defaults),isEmpty);
    final bindings=app.DesktopShortcutBindings.restore({'open':'Ctrl+Shift+O','help':'Off','grid':'Alt+G','palette':'Off','retired':'Ctrl+R'},defaults);
    expect(bindings,{'open':'Ctrl+Shift+O','help':'Off','grid':'Alt+G'});
    final changed=app.DesktopShortcutBindings.apply(defaults,bindings);
    expect(app.DesktopShortcutBindings.token(changed.first.shortcut),'Ctrl+Shift+O');
    expect(changed[1].shortcut,isNull);expect(changed[2].shortcut,defaults[2].shortcut);
    expect(changed[3].enabled,false);expect(app.DesktopShortcutBindings.token(changed[3].shortcut),'Alt+G');
  });
  test('workstation defaults do not discard valid saved custom shortcuts',(){
    const controlS=SingleActivator(LogicalKeyboardKey.keyS,control:true);
    const export=SingleActivator(LogicalKeyboardKey.keyE,control:true,shift:true);
    const enter=SingleActivator(LogicalKeyboardKey.enter,control:true);
    const defaults=[
      app.DesktopCommand('open','File','Choose photo',shortcut:SingleActivator(LogicalKeyboardKey.keyO,control:true)),
      app.DesktopCommand('undo','Edit','Undo',shortcut:SingleActivator(LogicalKeyboardKey.keyZ,control:true)),
      app.DesktopCommand('saveProject','File','Save project',shortcut:controlS),
      app.DesktopCommand('save','File','Export PNG',shortcut:export),
      app.DesktopCommand('phoneTap','File','Send',shortcut:enter),
      app.DesktopCommand('finish','Edit','Done'),
    ];
    // All of these explicit bindings were valid before the new defaults.
    final original={'open':'Alt+O','undo':'Ctrl+Shift+E','save':'Ctrl+S','finish':'Ctrl+Enter'};
    final restored=app.DesktopShortcutBindings.restore(original,defaults);
    expect(restored,{...original,'saveProject':'Off','phoneTap':'Off'});
    expect(app.DesktopShortcutBindings.unique(defaults,restored),isTrue);
    final priorExportChord={'open':'Alt+O','undo':'Ctrl+Shift+E'};
    final recovered=app.DesktopShortcutBindings.restore(priorExportChord,defaults);
    expect(recovered,{...priorExportChord,'save':'Off'});
    expect(app.DesktopShortcutBindings.unique(defaults,recovered),isTrue);
    // Explicit duplicate assignments remain invalid; an ordinary clean
    // preference file does not suppress the new default shortcuts.
    expect(app.DesktopShortcutBindings.restore({'undo':'Ctrl+Shift+E','open':'Ctrl+Shift+E'},defaults),isEmpty);
    expect(app.DesktopShortcutBindings.restore({},defaults),isEmpty);
  });
  testWidgets('custom shortcut changes, persists across restart, and resets through real command UI',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    addTearDown(()=>app.selectAppLanguage('en'));
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    String? bindings;
    var picks=0,reads=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'pick':picks++;return false;
        case 'desktopShortcuts':reads++;return bindings;
        case 'saveDesktopShortcuts':bindings=call.arguments as String;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> ctrl(LogicalKeyboardKey key,{bool shift=false})async{
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      if(shift)await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(key);
      if(shift)await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }
    Future<void> settings()async{
      await ctrl(LogicalKeyboardKey.keyK);
      await tester.enterText(find.byType(TextField),'Keyboard shortcuts');await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile,'Keyboard shortcuts'));await tester.pumpAndSettle();
      expect(find.widgetWithText(AlertDialog,'Keyboard shortcuts'),findsOneWidget);
    }
    final save=find.byKey(const ValueKey('windows-shortcut-save'));
    app.main();await tester.pumpAndSettle();expect(reads,1);
    expect(find.byTooltip('Choose photo (Ctrl+O)'),findsOneWidget);
    await ctrl(LogicalKeyboardKey.keyO);expect(picks,1);
    await settings();
    final modifier=find.byKey(const ValueKey('windows-shortcut-modifier-open-Ctrl'));
    final keyField=find.byKey(const ValueKey('windows-shortcut-key-open-O'));
    expect(tester.getRect(modifier).top,closeTo(tester.getRect(keyField).top,1));
    expect(tester.getRect(modifier).right,lessThan(tester.getRect(keyField).left));
    // A magnified narrow RTL dialog stacks the binding fields, retaining
    // the current value and an accessible Save without persisting anything.
    app.selectAppLanguage('ar');
    tester.view.physicalSize=const Size(620,700);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(modifier)),TextDirection.rtl);
    expect(tester.getRect(keyField).top,greaterThan(tester.getRect(modifier).bottom));
    expect(save.hitTestable(),findsOneWidget);
    expect(bindings,isNull);expect(tester.takeException(),isNull);
    app.selectAppLanguage('en');
    tester.view.physicalSize=const Size(1280,800);
    tester.platformDispatcher.textScaleFactorTestValue=1;
    await tester.pumpAndSettle();
    await tester.tap(modifier);await tester.pumpAndSettle();
    await tester.tap(find.text('Ctrl+Shift').last);await tester.pumpAndSettle();
    await tester.tap(save);await tester.pumpAndSettle();
    expect(jsonDecode(bindings!),{'open':'Ctrl+Shift+O'});
    expect(find.byTooltip('Choose photo (Ctrl+Shift+O)'),findsOneWidget);
    expect(find.byTooltip('Choose photo (Ctrl+O)'),findsNothing);
    await tester.tap(find.widgetWithText(SubmenuButton,'File'));await tester.pumpAndSettle();
    final menuOpen=tester.widget<MenuItemButton>(find.widgetWithText(MenuItemButton,'Choose photo'));
    expect(app.DesktopShortcutBindings.token(menuOpen.shortcut as SingleActivator?),'Ctrl+Shift+O');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
    await ctrl(LogicalKeyboardKey.keyO);expect(picks,1);
    await ctrl(LogicalKeyboardKey.keyO,shift:true);expect(picks,2);
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    app.main();await tester.pumpAndSettle();expect(reads,2);
    expect(find.byTooltip('Choose photo (Ctrl+Shift+O)'),findsOneWidget);
    await ctrl(LogicalKeyboardKey.keyO);expect(picks,2);
    await ctrl(LogicalKeyboardKey.keyO,shift:true);expect(picks,3);
    await settings();await tester.tap(find.widgetWithText(TextButton,'Reset'));await tester.pumpAndSettle();
    await tester.tap(save);await tester.pumpAndSettle();expect(jsonDecode(bindings!),isEmpty);
    expect(find.byTooltip('Choose photo (Ctrl+O)'),findsOneWidget);
    expect(find.byTooltip('Choose photo (Ctrl+Shift+O)'),findsNothing);
    await ctrl(LogicalKeyboardKey.keyO);expect(picks,4);
    await ctrl(LogicalKeyboardKey.keyO,shift:true);expect(picks,4);
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    app.main();await tester.pumpAndSettle();
    expect(reads,2);expect(find.byKey(const ValueKey('windows-command-menu')),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
  test('favourite commands restore distinct known IDs and preserve contextual availability',(){
    final commands=[
      for(var i=0;i<10;i++)app.DesktopCommand('cmd$i','Tools','Tool $i',run:i.isEven?_noop:null),
      const app.DesktopCommand('palette','Help','Search commands'),
      const app.DesktopCommand('favouriteCommands','Help','Favourite commands'),
    ];
    final ids=app.DesktopFavouriteCommands.restore(['cmd2','retired',42,'palette','cmd2','favouriteCommands',
      'cmd1','cmd5','cmd4','cmd7','cmd8','cmd9'],commands);
    expect(ids,['cmd2','cmd1','cmd5','cmd4','cmd7','cmd8']);
    final shown=app.DesktopFavouriteCommands.resolve(ids,commands);
    expect(shown.map((c)=>c.id),ids);
    expect(shown.where((c)=>c.enabled).map((c)=>c.id),['cmd2','cmd4','cmd8']);
    expect(app.DesktopFavouriteCommands.restore('malformed',commands),isEmpty);
  });
  for(final lang in ['en','ar'])testWidgets('desktop favourite commands remain responsive, bounded and persistent ($lang)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(()=>app.selectAppLanguage('en'));
    String? favourites;
    var reads=0,picks=0,writes=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':lang,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'pick':picks++;return false;
        case 'desktopFavouriteCommands':reads++;return favourites;
        case 'saveDesktopFavouriteCommands':favourites=call.arguments as String;writes++;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> palette()async{
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }
    Future<void> manage()async{
      await palette();await tester.enterText(find.byType(TextField),app.tr('Favourite commands'));await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile,app.tr('Favourite commands')));await tester.pumpAndSettle();
      expect(find.widgetWithText(AlertDialog,app.tr('Favourite commands')),findsOneWidget);
    }
    final strip=find.byKey(const ValueKey('windows-favourite-strip'));
    final open=find.byKey(const ValueKey('windows-favourite-command-open'));
    final tab=find.byKey(const ValueKey('windows-favourite-command-newTab'));
    final openChoice=find.byKey(const ValueKey('windows-favourite-choice-open'));
    final tabChoice=find.byKey(const ValueKey('windows-favourite-choice-newTab'));
    final save=find.byKey(const ValueKey('windows-favourite-save'));
    app.main();await tester.pumpAndSettle();expect(reads,1);expect(strip,findsNothing);
    await manage();
    final count=find.byKey(const ValueKey('windows-favourite-count'));
    String selectedCount()=>tester.widget<Text>(count).data!;
    expect(selectedCount(),'0/6');
    final tile=tester.widget<CheckboxListTile>(openChoice);
    expect(tile.controlAffinity,ListTileControlAffinity.leading);
    expect(tile.dense,isTrue);
    await tester.tap(openChoice);await tester.pumpAndSettle();
    expect(selectedCount(),'1/6');
    await tester.tap(tabChoice);await tester.pumpAndSettle();
    expect(selectedCount(),'2/6');
    tester.view.physicalSize=const Size(560,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    expect(tester.widget<CheckboxListTile>(openChoice).dense,isFalse);
    expect(tester.widget<CheckboxListTile>(openChoice).value,isTrue);
    expect(tester.widget<CheckboxListTile>(tabChoice).value,isTrue);
    Finder choice(String id)=>find.byKey(ValueKey('windows-favourite-choice-$id'));
    Future<void> select(String id)async{
      final row=choice(id);await tester.ensureVisible(row);await tester.pumpAndSettle();
      expect(row.hitTestable(),findsOneWidget);await tester.tap(row);await tester.pumpAndSettle();
    }
    for(final id in ['folder','collage','batchWorkspace','paste'])await select(id);
    expect(selectedCount(),'6/6');
    expect(tester.widget<CheckboxListTile>(choice('library')).onChanged,isNull);
    for(final id in ['folder','collage','batchWorkspace','paste'])await select(id);
    expect(selectedCount(),'2/6');
    await tester.ensureVisible(save);await tester.pumpAndSettle();
    expect(save.hitTestable(),findsOneWidget);
    tester.view.physicalSize=const Size(1280,800);
    tester.platformDispatcher.clearTextScaleFactorTestValue();await tester.pumpAndSettle();
    await tester.tap(save);await tester.pumpAndSettle();
    expect(jsonDecode(favourites!),['open','newTab']);expect(writes,1);
    expect(strip,findsOneWidget);expect(tester.widget<TextButton>(open).onPressed,isNotNull);
    expect(tester.widget<TextButton>(tab).onPressed,isNull);
    await tester.tap(open);await tester.pumpAndSettle();expect(picks,1);
    await palette();
    expect(find.byKey(const ValueKey('windows-favourite-palette-open')),findsOneWidget);
    expect(find.byKey(const ValueKey('windows-favourite-palette-newTab')),findsNothing);
    await tester.tap(find.byKey(const ValueKey('windows-favourite-palette-open')));await tester.pumpAndSettle();
    expect(picks,2);
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    app.main();await tester.pumpAndSettle();expect(reads,2);expect(strip,findsOneWidget);
    tester.view.physicalSize=const Size(1000,800);await tester.pumpAndSettle();expect(strip,findsNothing);
    await palette();expect(find.byKey(const ValueKey('windows-favourite-palette-open')),findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton,app.tr('Cancel')));await tester.pumpAndSettle();
    tester.view.physicalSize=const Size(1280,800);await tester.pumpAndSettle();
    await manage();await tester.tap(openChoice);await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton,app.tr('Cancel')));await tester.pumpAndSettle();
    expect(open,findsOneWidget);expect(writes,1);
    await manage();await tester.tap(openChoice);await tester.pumpAndSettle();
    await tester.tap(save);await tester.pumpAndSettle();
    expect(open,findsNothing);expect(tab,findsOneWidget);expect(jsonDecode(favourites!),['newTab']);
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    app.main();await tester.pumpAndSettle();expect(reads,2);expect(writes,2);expect(strip,findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
  test('toolbar preferences keep independent order, remove retired IDs and append new favourites',(){
    const commands=[
      app.DesktopCommand('open','File','Choose photo'),app.DesktopCommand('grid','Image','Grid'),
      app.DesktopCommand('auto','Tools','Auto'),app.DesktopCommand('palette','Help','Search commands'),
    ];
    final toolbar=app.DesktopToolbarPreferences.restore({'visible':false,'order':['grid','retired','open','grid',42,'palette']},commands);
    expect(toolbar.visible,false);expect(toolbar.order,['grid','open']);
    expect(toolbar.ordered(['open','grid','auto']),['grid','open','auto']);
    expect(toolbar.prune(['open','auto']).ordered(['open','auto','grid']),['open','auto','grid']);
    final invalid=app.DesktopToolbarPreferences.restore({'visible':'bad','order':'bad'},commands);
    expect(invalid.visible,true);expect(invalid.order,isEmpty);
  });
  for(final lang in ['en','ar'])testWidgets('toolbar order and responsive layout remain persistent and independent ($lang)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(()=>app.selectAppLanguage('en'));
    String? toolbar;
    var toolbarReads=0,favouriteWrites=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':lang,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'desktopFavouriteCommands':return jsonEncode(['open','grid']);
        case 'saveDesktopFavouriteCommands':favouriteWrites++;return true;
        case 'desktopToolbar':toolbarReads++;return toolbar;
        case 'saveDesktopToolbar':toolbar=call.arguments as String;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> palette()async{
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }
    Future<void> customise()async{
      await palette();await tester.enterText(find.byType(TextField),app.tr('Customise toolbar'));await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile,app.tr('Customise toolbar')));await tester.pumpAndSettle();
      expect(find.widgetWithText(AlertDialog,app.tr('Customise toolbar')),findsOneWidget);
    }
    final strip=find.byKey(const ValueKey('windows-favourite-strip'));
    final open=find.byKey(const ValueKey('windows-favourite-command-open'));
    final grid=find.byKey(const ValueKey('windows-favourite-command-grid'));
    final save=find.byKey(const ValueKey('windows-toolbar-save'));
    app.main();await tester.pumpAndSettle();expect(toolbarReads,1);expect(strip,findsOneWidget);
    expect(tester.getCenter(open).dx,lang=='ar'?greaterThan(tester.getCenter(grid).dx):lessThan(tester.getCenter(grid).dx));
    await tester.tap(find.byKey(const ValueKey('windows-toolbar-customise')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AlertDialog,app.tr('Customise toolbar')),findsOneWidget);
    Finder key(String id)=>find.byKey(ValueKey(id));
    final title=key('windows-toolbar-label-grid'),up=key('windows-toolbar-up-grid'),down=key('windows-toolbar-down-grid');
    expect(tester.widget<Text>(key('windows-toolbar-position-open')).data,'1');
    expect(tester.widget<Text>(key('windows-toolbar-position-grid')).data,'2');
    expect(tester.getRect(up).center.dy,closeTo(tester.getRect(title).center.dy,1));
    expect(tester.getRect(up).center.dy,closeTo(tester.getRect(down).center.dy,1));
    if(lang=='ar')expect(tester.getRect(up).right,lessThanOrEqualTo(tester.getRect(title).left));
    else expect(tester.getRect(up).left,greaterThanOrEqualTo(tester.getRect(title).right));
    tester.view.physicalSize=const Size(560,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    await tester.ensureVisible(up);await tester.pumpAndSettle();
    expect(up.hitTestable(),findsOneWidget);
    expect(tester.getRect(up).top,greaterThanOrEqualTo(tester.getRect(title).bottom));
    expect(tester.takeException(),isNull);
    tester.view.physicalSize=const Size(1280,800);
    tester.platformDispatcher.clearTextScaleFactorTestValue();await tester.pumpAndSettle();
    await tester.tap(up);await tester.pumpAndSettle();
    await tester.tap(save);await tester.pumpAndSettle();
    expect(jsonDecode(toolbar!),{'visible':true,'order':['grid','open']});
    expect(tester.getCenter(grid).dx,lang=='ar'?greaterThan(tester.getCenter(open).dx):lessThan(tester.getCenter(open).dx));
    expect(tester.widget<TextButton>(grid).onPressed,isNull);
    await customise();await tester.tap(find.byKey(const ValueKey('windows-toolbar-visible')));await tester.pumpAndSettle();
    await tester.tap(save);await tester.pumpAndSettle();
    expect(strip,findsNothing);expect(jsonDecode(toolbar!)['visible'],false);
    await palette();expect(find.byKey(const ValueKey('windows-favourite-palette-open')),findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton,app.tr('Cancel')));await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    app.main();await tester.pumpAndSettle();expect(toolbarReads,2);expect(strip,findsNothing);
    await customise();await tester.tap(find.widgetWithText(TextButton,app.tr('Reset')));await tester.pumpAndSettle();
    await tester.tap(save);await tester.pumpAndSettle();
    expect(strip,findsOneWidget);expect(tester.getCenter(open).dx,lang=='ar'?greaterThan(tester.getCenter(grid).dx):lessThan(tester.getCenter(grid).dx));
    expect(jsonDecode(toolbar!),{'visible':true,'order':['open','grid']});
    expect(favouriteWrites,0);
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    app.main();await tester.pumpAndSettle();expect(toolbarReads,2);expect(strip,findsNothing);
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
    expect(find.byTooltip('Reset inspection zoom (Ctrl+0)'),findsOneWidget);
    final middle=await tester.startGesture(center,kind:PointerDeviceKind.mouse,buttons:kMiddleMouseButton);
    await middle.moveBy(const Offset(24,15));await middle.up();await tester.pumpAndSettle();
    await ctrl(LogicalKeyboardKey.keyK);
    expect(find.byType(AlertDialog),findsOneWidget);
    await tester.enterText(find.byType(TextField),'reset inspection zoom');
    await tester.pumpAndSettle();
    // Text entry owns its keys; Ctrl+O must not open a second picker.
    await ctrl(LogicalKeyboardKey.keyO);expect(picks,1);
    await tester.tap(find.widgetWithText(ListTile,'Reset inspection zoom'));await tester.pumpAndSettle();
    expect(find.byTooltip('Reset inspection zoom (Ctrl+0)'),findsNothing);
    expect(last,before);expect(renders,count);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
  for(final desktop in [true,false]){
    testWidgets('matching tooltips follow restored bindings and actual action availability (desktop=$desktop)',(tester)async{
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      tester.view.physicalSize=desktop?const Size(1280,800):const Size(390,844);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      int renders=0,reads=0;
      Map? lastRecipe;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
            'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
            'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
          case 'projects':case 'list':return [];
          case 'desktopShortcuts':reads++;return jsonEncode({'open':'Off','settings':'Alt+S',
            'undo':'Ctrl+Shift+E','fullscreen':'Alt+F11','newTab':'Off','finish':'Ctrl+Shift+Enter',
            'auto':'Ctrl+Shift+U','closeTab':'Ctrl+Shift+W','historyPanel':'Alt+H'});
          case 'pick':case 'saveProject':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':return png;
          case 'draft':return {'texture':300};
          case 'render':renders++;lastRecipe=Map.of(call.arguments as Map);
            return {'texture':1200,'thumb':png};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      expect(reads,desktop?1:0);
      expect(find.byTooltip('Choose photo (Ctrl+O)'),findsNothing);
      expect(find.byTooltip('Choose photo'),desktop?findsOneWidget:findsNothing);
      expect(find.byTooltip(desktop?'Settings (Alt+S)':'Settings'),desktop?findsWidgets:findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
      expect(renders,greaterThan(0));
      // Undo cannot run without an edit and must not display an active chord.
      expect(find.byTooltip('Undo').hitTestable(),findsOneWidget);
      expect(find.byTooltip('Undo (Ctrl+Shift+E)'),findsNothing);
      if(desktop){
        expect(find.byTooltip('Full-screen editing (Alt+F11)'),findsOneWidget);
        expect(find.byTooltip('Full-screen editing (F11)'),findsNothing);
        expect(find.byTooltip('Open photo in new tab'),findsOneWidget);
        expect(find.byTooltip('Open photo in new tab (Ctrl+T)'),findsNothing);
        expect(find.byTooltip('Auto (Ctrl+Shift+U)'),findsOneWidget);
        expect(find.byTooltip('Done (Ctrl+Shift+Enter)'),findsOneWidget);
        expect(find.byTooltip('Close tab (Ctrl+Shift+W)'),findsOneWidget);
        expect(find.byTooltip('Adjustment history (Alt+H)'),findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('windows-history-toggle')));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Show adjustments (Alt+H)'),findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('windows-history-toggle')));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Adjustment history (Alt+H)'),findsOneWidget);
      }else{
        expect(find.byTooltip('Auto (Ctrl+Shift+U)'),findsNothing);
        expect(find.byTooltip('Done (Ctrl+Shift+Enter)'),findsNothing);
      }
      final recipe=Map.of(lastRecipe!),count=renders;
      // Pointer hover merely reveals the tooltip, never invokes a command.
      if(desktop){
        final gesture=await tester.createGesture(kind:PointerDeviceKind.mouse);
        await gesture.addPointer(location:Offset.zero);
        await gesture.moveTo(tester.getCenter(find.byTooltip('Full-screen editing (Alt+F11)')));
        await tester.pump(const Duration(milliseconds:900));await tester.pumpAndSettle();
        expect(find.text('Full-screen editing (Alt+F11)'),findsOneWidget);
        await gesture.removePointer();await tester.pumpAndSettle();
      }
      expect(lastRecipe,recipe);expect(renders,count);
      if(desktop){
        await tester.tap(find.byKey(const ValueKey('windows-section-Frame')));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Fill'));await tester.pumpAndSettle();
      expect(find.byTooltip(desktop?'Undo (Ctrl+Shift+E)':'Undo').hitTestable(),findsOneWidget);
      if(desktop)expect(find.byTooltip('Undo'),findsNothing);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }

}

