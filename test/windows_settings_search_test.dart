// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (lang,dpr,density) in [
    ('en',1.25,VisualDensity.standard),('ar',2.0,VisualDensity.compact),
  ])testWidgets('Windows retains Settings navigation where large text fits ($lang, $dpr)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    app.selectAppLanguage(lang);
    addTearDown((){debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');});
    tester.view.devicePixelRatio=dpr;
    tester.view.physicalSize=Size(1280*dpr,900*dpr);
    tester.platformDispatcher.textScaleFactorTestValue=1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final calls=<String>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Dark',
        'animationMode':'Off','startupAnimation':false};
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark).copyWith(visualDensity:density),
      builder:(_,child)=>Directionality(textDirection:lang=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    final rail=find.byKey(const ValueKey('windows-settings-navigation'));
    final detail=find.byKey(const ValueKey('windows-settings-detail'));
    final frame=find.byKey(const ValueKey('settings-category-frame'));
    final search=find.byKey(const ValueKey('settings-search'));
    void checkSearch(Finder target,String label){
      final field=tester.widget<TextField>(target),theme=Theme.of(tester.element(target));
      expect(field.decoration!.labelText,app.tr(label));
      expect(field.decoration!.filled,isFalse);
      expect(field.decoration!.border,isNull,reason:'Inherit the Windows outlined field');
      expect(theme.inputDecorationTheme.border,isA<OutlineInputBorder>());
      expect(theme.inputDecorationTheme.focusedBorder!.borderSide.width,2);
      expect(target.hitTestable(),findsOneWidget);
    }
    checkSearch(search,'Search settings');
    expect(tester.getSize(rail).width,234);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    final railRect=tester.getRect(rail),detailRect=tester.getRect(detail);
    expect(railRect.width,360);
    checkSearch(search,'Search settings');
    expect(railRect.overlaps(detailRect),isFalse);
    expect(detailRect.width,greaterThanOrEqualTo(560));
    expect(lang=='ar'?railRect.left-detailRect.right:detailRect.left-railRect.right,closeTo(1,1));
    expect(frame.hitTestable(),findsOneWidget);
    Future<void> key(LogicalKeyboardKey k)async{
      await tester.sendKeyEvent(k);await tester.pumpAndSettle();
    }
    await key(LogicalKeyboardKey.f6);
    await key(LogicalKeyboardKey.arrowDown);
    await key(LogicalKeyboardKey.enter);
    expect(tester.widget<ListTile>(frame).selected,isTrue);
    expect(find.text(app.tr('Frame hardware')),findsOneWidget);
    // Reflow to one column only when the logical workspace really is too
    // narrow, retaining the selected category across both transitions.
    tester.view.physicalSize=Size(700*dpr,560*dpr);
    await tester.pumpAndSettle();
    expect(rail,findsNothing);
    expect(find.text(app.tr('Frame hardware')),findsOneWidget);
    tester.view.physicalSize=Size(1280*dpr,900*dpr);
    await tester.pumpAndSettle();
    expect(tester.widget<ListTile>(frame).selected,isTrue);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await key(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(tester.widget<TextField>(search).focusNode!.hasFocus,isTrue);
    await tester.enterText(search,app.tr('Startup animation'));
    await tester.pumpAndSettle();
    final result=find.widgetWithText(ListTile,app.tr('Startup animation'));
    expect(result,findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    final toggle=find.byKey(const ValueKey('settings-startup-animation'));
    expect(toggle.hitTestable(),findsOneWidget);
    expect(tester.widget<SwitchListTile>(toggle).value,isFalse);
    expect(calls,['settings'],reason:'Navigation, search and reflow must not write preferences');
    final help=find.byKey(const ValueKey('settings-category-help'));
    await tester.ensureVisible(help);await tester.pumpAndSettle();
    await tester.tap(help);await tester.pumpAndSettle();
    final helpSearch=find.byKey(const ValueKey('help-search'));
    checkSearch(helpSearch,'Search help');
    await tester.enterText(helpSearch,app.tr('Dithering and smooth gradients'));
    await tester.pumpAndSettle();
    final guide=find.byKey(const ValueKey('help-guide-dither'));
    expect(guide,findsOneWidget);
    tester.view.physicalSize=Size(700*dpr,560*dpr);
    await tester.pumpAndSettle();
    expect(rail,findsNothing);
    checkSearch(helpSearch,'Search help');
    expect(tester.widget<TextField>(helpSearch).controller!.text,app.tr('Dithering and smooth gradients'));
    expect(guide,findsOneWidget);
    final clear=find.descendant(of:helpSearch,matching:find.byTooltip(app.tr('Clear search')));
    expect(clear.hitTestable(),findsOneWidget);await tester.tap(clear);await tester.pumpAndSettle();
    expect(tester.widget<TextField>(helpSearch).controller!.text,isEmpty);
    expect(find.widgetWithText(ListTile,app.tr('Getting started')),findsOneWidget);
    expect(calls,['settings'],reason:'Help search and reflow must not write preferences');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
    app.selectAppLanguage('en');
  });
  testWidgets('Windows search exposes startup animation as its own preference',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Dark',
        'animationMode':'Off','startupAnimation':false};
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.byKey(const ValueKey('settings-search')))).visualDensity,VisualDensity.standard);
    await tester.enterText(find.byKey(const ValueKey('settings-search')),'Startup animation');
    await tester.pumpAndSettle();
    final result=find.widgetWithText(ListTile,'Startup animation');
    expect(result,findsOneWidget);
    await tester.tap(result);await tester.pumpAndSettle();
    final toggle=find.byKey(const ValueKey('settings-startup-animation'));
    expect(toggle.hitTestable(),findsOneWidget);
    expect(tester.widget<SwitchListTile>(toggle).value,isFalse);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('Windows settings search finds choice descriptions without changing preferences',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final calls=<String>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Dark',
        'animationMode':'Off','renderBudget':'Balanced'};
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    final search=find.byKey(const ValueKey('settings-search'));
    Future<void> key(LogicalKeyboardKey k)async{
      await tester.sendKeyEvent(k);await tester.pumpAndSettle();
    }
    await key(LogicalKeyboardKey.f6);
    await key(LogicalKeyboardKey.arrowDown);
    await key(LogicalKeyboardKey.enter);
    expect(find.text('Frame hardware'),findsOneWidget);
    await key(LogicalKeyboardKey.tab);
    final focused=FocusManager.instance.primaryFocus!.context!.findAncestorWidgetOfExactType<ListTile>();
    expect((focused!.title as Text).data,'Frame hardware');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await key(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(tester.widget<TextField>(search).focusNode!.hasFocus,isTrue);
    await tester.enterText(search,'smaller drafts');await tester.pumpAndSettle();
    await key(LogicalKeyboardKey.escape);
    expect(find.text('Frame hardware'),findsOneWidget);
    await tester.enterText(search,'smaller drafts');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(RadioListTile<String>,'Power saving').hitTestable(),findsOneWidget);
    final focusedChoice=FocusManager.instance.primaryFocus!.context!.findAncestorWidgetOfExactType<RadioListTile<String>>();
    expect(focusedChoice?.groupValue,'Balanced');
    final nav=find.byKey(const ValueKey('settings-category-appearance'));
    final before=tester.getTopLeft(nav);
    final control=find.widgetWithText(RadioListTile<String>,'Power saving');
    final y=tester.getTopLeft(control).dy;
    await tester.sendEventToBinding(PointerScrollEvent(position:tester.getCenter(control),scrollDelta:const Offset(0,-100)));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(control).dy,greaterThan(y));
    expect(tester.getTopLeft(nav),before);
    await tester.tap(nav,kind:PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.text('Windows appearance'),findsOneWidget);
    expect(calls,['settings']);
    await tester.tap(find.byType(BackButton));await tester.pumpAndSettle();
    await tester.enterText(search,'smaller drafts');await tester.pumpAndSettle();
    final result=find.text('Power saving');
    expect(result,findsOneWidget);
    await tester.tap(result);await tester.pumpAndSettle();
    expect(find.text('Editor & rendering'),findsOneWidget);
    final choice=find.widgetWithText(RadioListTile<String>,'Power saving');
    expect(choice.hitTestable(),findsOneWidget);
    expect(tester.widget<RadioListTile<String>>(choice).groupValue,'Balanced');
    expect(calls, ['settings']);
    await tester.tap(find.byType(BackButton));await tester.pumpAndSettle();
    await tester.enterText(search,'bluetooth');await tester.pumpAndSettle();
    expect(find.text('Fast Bluetooth transfer'),findsOneWidget);
    expect(find.text('NFC tap vibration'),findsNothing);
    expect(find.text('Windows NFC remote'),findsNothing);
    expect(calls,['settings']);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize=const Size(600,480);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('settings-close')),findsNothing);
    expect(tester.widget<TextField>(search).controller!.text,'bluetooth');
    tester.view.physicalSize=const Size(960,640);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('settings-close')),findsOneWidget);
    expect(tester.widget<TextField>(search).controller!.text,'bluetooth');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('Windows Fast Bluetooth preference controls the next send and persists from either surface',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1100,800);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    app.selectAppLanguage('en');
    bool? fast;
    final writes=<bool>[];
    final starts=<String>[];
    var status='Waiting for phone tap (90 seconds)';
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':'skipper','presets':'{}','appearance':'Dark',
          'animationMode':'Off',if(fast!=null)'fast':fast};
        case 'setting':
          final args=call.arguments as Map;
          expect(args['key'],'fast');
          final value=args['value'] as bool;
          writes.add(value);fast=value;return true;
        case 'tapPaired':return true;
        case 'tapAddresses':return '192.168.0.10';
        case 'tapStart':
        case 'tapStartFast':starts.add(call.method);return true;
        case 'tapStatus':return status;
        case 'tapStop':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> press(Finder item)async{
      await tester.ensureVisible(item);await tester.pumpAndSettle();
      expect(item.hitTestable(),findsOneWidget);
      await tester.tap(item);await tester.pumpAndSettle();
    }
    final toggle=find.widgetWithText(SwitchListTile,'Fast Bluetooth transfer');
    Future<void> openSettings()async{
      await tester.pumpWidget(MaterialApp(key:const ValueKey('fast-settings'),
        theme:app.studioTheme(Brightness.dark),home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('settings-search')),'Fast Bluetooth');
      await tester.pumpAndSettle();
      await press(find.widgetWithText(ListTile,'Fast Bluetooth transfer'));
    }
    await openSettings();
    expect(tester.widget<SwitchListTile>(toggle).value,isFalse);
    expect(writes,isEmpty,reason:'Reading the default is not a preference write');
    expect(find.text('NFC tap vibration'),findsNothing);
    await press(toggle);
    expect(tester.widget<SwitchListTile>(toggle).value,isTrue);
    expect(writes,[true]);
    await tester.pumpWidget(MaterialApp(key:const ValueKey('fast-phone-tap'),
      theme:app.studioTheme(Brightness.dark),home:Scaffold(body:Builder(builder:(ctx)=>
        TextButton(onPressed:()=>app.showPhoneTap(ctx),child:const Text('Open'))))));
    await tester.pumpAndSettle();
    await press(find.text('Open'));
    final summary=find.byKey(const ValueKey('windows-connection-summary'));
    expect(tester.widget<Text>(summary).data,contains('Fast Bluetooth'));
    await press(find.text('Transfer options'));
    expect(tester.widget<SwitchListTile>(toggle).value,isTrue);
    await press(find.text('Wait for tap'));
    expect(starts,['tapStartFast']);
    status='Transfer stopped. Check Bluetooth, frame access and range.';
    await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
    await press(find.text('Transfer options'));
    await press(toggle);
    expect(writes,[true,false]);
    expect(tester.widget<SwitchListTile>(toggle).value,isFalse);
    expect(tester.widget<Text>(summary).data,contains('Standard Bluetooth'));
    status='Waiting for phone tap (90 seconds)';
    await press(find.text('Try again'));
    expect(starts,['tapStartFast','tapStart']);
    await press(find.text('Stop and close'));
    await press(find.text('Open'));
    expect(tester.widget<Text>(summary).data,contains('Standard Bluetooth'));
    await press(find.text('Close'));
    await openSettings();
    expect(tester.widget<SwitchListTile>(toggle).value,isFalse);
    expect(writes,[true,false]);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
