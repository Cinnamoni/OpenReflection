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
    expect(find.text('Fast Bluetooth transfer'),findsNothing);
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
}
