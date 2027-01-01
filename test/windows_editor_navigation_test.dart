// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final mode in ['default','customF6','narrow','localizedNb','localizedJa'])testWidgets(
      switch(mode){'customF6'=>'Custom F6 leaves reverse pane navigation available',
        'narrow'=>'F6 is safe when the menu bar is absent',
        'localizedNb'=>'Compact Windows editor labels use Norwegian',
        'localizedJa'=>'Compact Windows editor labels use Japanese',
        _=>'Unified Editor supports keyboard, mouse and inspector navigation'},(tester)async{
    final customF6=mode=='customF6';
    final language=mode=='localizedNb'?'nb':mode=='localizedJa'?'ja':'en';
    addTearDown(()=>app.selectAppLanguage('en'));
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1440,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAMAAAAECAIAAADETxJQAAAAF0lEQVR4nGMMKF/MwMDAwMDAxAAD2FgANjEBci055h0AAAAASUVORK5CYII=');
    int renders=0,drafts=0,snapshots=0;
    bool pro=false;
    Map? savedLayout;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'saveDesktopLayout':savedLayout=jsonDecode(call.arguments as String) as Map;return true;
        case 'desktopLayout':return mode=='customF6'?jsonEncode({'groups':{'Profile':false,'Rendering':true}}):null;
        case 'setting':
          if(call.arguments['key']=='proEdit')pro=call.arguments['value'] as bool;
          return true;
        case 'claimLaunchAnimation':return false;
        case 'desktopShortcuts':return customF6?'{"historyPanel":"F6"}':null;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':language,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':case 'smartImage':return [];
        case 'pick':case 'saveProject':case 'releaseSource':return true;
        case 'source':return [-1,800,1000,1];
        case 'snapshot':snapshots++;return png;
        case 'draft':drafts++;return null;
        case 'render':renders++;return {'bytes':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    if(mode=='narrow'){
      tester.view.physicalSize=const Size(680,900);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('windows-command-menu')),findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);
      expect(find.byKey(const ValueKey('home-choose-photo')),findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
      return;
    }
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pump();
    await tester.pump(const Duration(milliseconds:350));
    await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:100)));
    await tester.pumpAndSettle();

    Finder by(String name)=>find.byKey(ValueKey('windows-$name'));
    Future<void> tap(String name)async{
      await tester.tap(by(name));await tester.pumpAndSettle();
    }
    Future<void> chord(LogicalKeyboardKey modifier,LogicalKeyboardKey key)async{
      await tester.sendKeyDownEvent(modifier);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(modifier);
      await tester.pumpAndSettle();
    }
    expect(by('mode-quick'),findsNothing);
    expect(by('pro-tool-options'),findsNothing);
    expect(by('mode-pro'),findsNothing);
    expect(by('editor-choice-Profile'),customF6?findsNothing:findsOneWidget);
    expect(by('editor-choice-Dither'),customF6?findsOneWidget:findsNothing);
    expect(tester.widget<ListTile>(by('section-Adjust')).selected,isTrue);
    if(language!='en'){
      expect(app.currentLanguage.code,language);
      final labels=language=='nb'
        ?const ['Enkel','Avansert','Sammenlign rastrering','Eget visningsvindu','Zoom inn','Zoom ut']
        :const ['クイック','プロ','ディザー比較','別ウィンドウで表示','拡大','縮小'];
      for(final (key,label) in [
        ('side-compareDither',labels[2]),('side-detachPreview',labels[3]),
      ])expect(find.descendant(of:by(key),matching:find.text(label)),findsOneWidget,reason:'$language $key');
      await tap('section-Adjust');
      expect(tester.widget<IconButton>(by('zoom-in')).tooltip,'${labels[4]} (Ctrl++)');
      expect(tester.widget<IconButton>(by('zoom-out')).tooltip,'${labels[5]} (Ctrl+−)');
      final inspector=find.byKey(const PageStorageKey('windows-adjustment-list'));
      for(final label in ['Options','Reset section']){
        final caption=find.descendant(of:inspector,matching:find.text(app.tr(label)));
        expect(caption,findsOneWidget);
        await tester.ensureVisible(caption);await tester.pumpAndSettle();
        expect(caption.hitTestable(),findsOneWidget);
      }
      expect(tester.takeException(),isNull);
      tester.view.physicalSize=const Size(1120,900);
      tester.platformDispatcher.textScaleFactorTestValue=1.25;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      final reset=find.descendant(of:inspector,matching:find.text(app.tr('Reset section')));
      expect(reset,findsOneWidget);
      await tester.ensureVisible(reset);await tester.pumpAndSettle();
      expect(reset.hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
      return;
    }
    if(customF6){
      expect(find.byTooltip('Adjustment history (F6)'),findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);await tester.pumpAndSettle();
      expect(find.byKey(const PageStorageKey('windows-history-list')),findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);await tester.pumpAndSettle();
      expect(find.byKey(const PageStorageKey('windows-history-list')),findsNothing);
      await chord(LogicalKeyboardKey.shiftLeft,LogicalKeyboardKey.f6);
      expect(FocusManager.instance.primaryFocus!.context!.findAncestorWidgetOfExactType<FocusScope>()!.focusNode!.debugLabel,
        'Editor properties');
      await chord(LogicalKeyboardKey.shiftLeft,LogicalKeyboardKey.f6);
      expect(FocusManager.instance.primaryFocus!.context!.findAncestorWidgetOfExactType<FocusScope>()!.focusNode!.debugLabel,
        'Editor canvas');
      expect(find.byKey(const PageStorageKey('windows-history-list')),findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
      return;
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.f6);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus!.context!.findAncestorWidgetOfExactType<FocusScope>()!.focusNode!.debugLabel,
      'Editor tools');
    await tester.sendKeyEvent(LogicalKeyboardKey.f6);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus!.context!.findAncestorWidgetOfExactType<FocusScope>()!.focusNode!.debugLabel,
      'Editor canvas');
    await tester.sendKeyEvent(LogicalKeyboardKey.f6);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus!.context!.findAncestorWidgetOfExactType<FocusScope>()!.focusNode!.debugLabel,
      'Editor properties');
    await chord(LogicalKeyboardKey.shiftLeft,LogicalKeyboardKey.f6);
    expect(FocusManager.instance.primaryFocus!.context!.findAncestorWidgetOfExactType<FocusScope>()!.focusNode!.debugLabel,
      'Editor canvas');
    await tap('history-toggle');
    await chord(LogicalKeyboardKey.altLeft,LogicalKeyboardKey.digit5);
    expect(tester.widget<ListTile>(by('section-Adjust')).selected,isTrue);
    expect(by('history-list'),findsNothing);
    final before=(renders,drafts,snapshots);
    expect(tester.widget<CheckboxListTile>(by('legacy-profiles')).value,isFalse);
    await tap('legacy-profiles');
    expect(savedLayout?['groups']['Legacy'],isTrue);
    await tap('legacy-profiles');
    expect(savedLayout?['groups']['Legacy'],isFalse);
    final profile=find.byKey(const PageStorageKey('windows-group-Profile'));
    final heading=find.descendant(of:profile,matching:find.byType(ListTile)).first;
    await tester.tap(heading);await tester.pumpAndSettle();
    expect(savedLayout?['groups']['Profile'],isFalse);
    expect(by('editor-choice-Profile'),findsNothing);
    await tester.tap(heading);await tester.pumpAndSettle();
    expect(savedLayout?['groups']['Profile'],isTrue);
    expect((renders,drafts,snapshots),before);
    await chord(LogicalKeyboardKey.controlLeft,LogicalKeyboardKey.equal);
    expect(find.descendant(of:by('canvas-zoom'),matching:find.text('1.5×')),findsOneWidget);
    await tap('zoom-out');
    expect(find.descendant(of:by('canvas-zoom'),matching:find.text('1×')),findsOneWidget);
    expect((renders,drafts,snapshots),before);
    final slider=find.byKey(const ValueKey('value-Brightness'));
    await tester.ensureVisible(slider);await tester.pumpAndSettle();
    final value=tester.widget<Slider>(slider).value;
    await tester.sendEventToBinding(PointerScrollEvent(position:tester.getCenter(slider),
      scrollDelta:const Offset(0,40)));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value,value);
    expect((renders,drafts,snapshots),before);
    await tester.ensureVisible(slider);await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendEventToBinding(PointerScrollEvent(position:tester.getCenter(slider),
      scrollDelta:const Offset(0,-40)));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value,value+1);
    final edited=(renders,drafts,snapshots);
    expect(pro,isFalse);
    expect(by('pro-tool-options'),findsNothing);
    await tester.tap(find.widgetWithText(SubmenuButton,'Tools'));await tester.pumpAndSettle();
    final options=find.widgetWithText(MenuItemButton,'Options');
    expect(options,findsOneWidget);
    expect(tester.widget<MenuItemButton>(options).onPressed,isNotNull);
    await tester.tap(options);await tester.pumpAndSettle();
    expect(by('tool-dialog'),findsNothing);
    expect(by('close-options'),findsOneWidget);
    expect(find.byKey(const ValueKey('option-panel-Adjust')),findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
    expect(by('tool-dialog'),findsNothing);
    expect(by('close-options'),findsNothing);
    expect(by('pro-selective'),findsOneWidget);
    await tap('toggle-inspector');
    await tap('section-Looks');
    expect(by('history-toggle').hitTestable(),findsOneWidget);
    expect(tester.widget<ListTile>(by('section-Looks')).selected,isTrue);
    expect(by('editor-choice-Filter'),findsOneWidget);
    expect(by('editor-choice-Texture'),findsOneWidget);
    await tester.tap(find.widgetWithText(SubmenuButton,'Tools'));await tester.pumpAndSettle();
    await tester.tap(options);await tester.pumpAndSettle();
    expect(by('tool-dialog'),findsNothing);
    for(final group in ['Looks','Color','Dither','Looks']){
      await tester.tap(find.byKey(ValueKey('option-tab-$group')));await tester.pumpAndSettle();
      expect(find.byKey(ValueKey('option-panel-$group')),findsOneWidget);
      expect(tester.widget<ListTile>(by('section-$group')).selected,isTrue);
    }
    await tap('close-options');
    await tap('section-Color');
    expect(by('pro-mixer'),findsOneWidget);
    await tap('section-Adjust');
    expect(pro,isFalse);
    expect(by('mode-quick'),findsNothing);
    expect((renders,drafts,snapshots),edited);
    final field=by('inline-value-Brightness');
    await tester.ensureVisible(field);await tester.pumpAndSettle();
    await tester.tap(field);await tester.pumpAndSettle();
    await tester.sendEventToBinding(PointerScrollEvent(position:tester.getCenter(field),
      scrollDelta:const Offset(0,-40)));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value,value+2);
    await tester.tap(by('label-Brightness'),buttons:kSecondaryMouseButton);await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>,'Reset'));await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value,value);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });

  test('an existing assignment takes priority over a new section shortcut',(){
    final commands=[
      const app.DesktopCommand('open','File','Open'),
      const app.DesktopCommand('section-Frame','Image','Frame',
        shortcut:SingleActivator(LogicalKeyboardKey.digit1,alt:true)),
    ];
    final restored=app.DesktopShortcutBindings.restore({'open':'Alt+1'},commands);
    expect(restored['open'],'Alt+1');
    expect(restored['section-Frame'],app.DesktopShortcutBindings.off);
  });
}
