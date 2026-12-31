// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows appearance groups reflow without changing preferences on Cancel ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1200,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final writes=<Map<String,dynamic>>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':'skipper','presets':'{}','languageCode':language,'animationMode':'Off'};
        case 'saveDesktopVisual':writes.add(jsonDecode(call.arguments as String) as Map<String,dynamic>);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null,initialCategory:'appearance')));
    await tester.pumpAndSettle();
    final entry=find.widgetWithText(ListTile,app.tr('Windows appearance'));
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    Finder group(String name)=>find.byKey(ValueKey('windows-appearance-$name'));
    Finder choice(String type,String value)=>find.byKey(ValueKey('windows-appearance-$type-$value'));
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    final apply=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Apply')));
    Future<void> tap(Finder target)async{
      if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,125,scrollable:find.byType(Scrollable).last);
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    await tap(entry);
    expect(dialog,findsOneWidget);
    final originalStyle=tester.widget<RadioListTile<String>>(choice('style','Shared')).groupValue!;
    final originalDensity=tester.widget<RadioListTile<String>>(choice('density','Comfortable')).groupValue!;
    final nextDensity=originalDensity=='Comfortable'?'Compact':'Comfortable';
    expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
    final styleRect=tester.getRect(group('style')),densityRect=tester.getRect(group('density'));
    expect(styleRect.top,closeTo(densityRect.top,.01));
    expect(styleRect.overlaps(densityRect),isFalse);
    await tap(choice('style','Fluent Dark'));
    expect(tester.widget<SwitchListTile>(group('accent')).onChanged,isNotNull);
    await tap(choice('density',nextDensity));
    tester.view.physicalSize=const Size(480,400);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(tester.getRect(group('density')).top,greaterThan(tester.getRect(group('style')).bottom));
    expect(tester.takeException(),isNull);
    await tap(cancel);expect(writes,isEmpty);
    tester.view.physicalSize=const Size(1200,850);tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();await tap(entry);
    expect(tester.widget<RadioListTile<String>>(choice('style',originalStyle)).selected,isTrue);
    expect(tester.widget<RadioListTile<String>>(choice('density',originalDensity)).selected,isTrue);
    await tap(choice('density',nextDensity));await tap(apply);
    expect(writes,hasLength(1));
    expect(writes.single['style'],originalStyle);
    expect(writes.single['density'],nextDensity);
    // Restore the starting density so the next language fixture is independent.
    await tap(entry);await tap(choice('density',originalDensity));await tap(apply);
    expect(writes.last['density'],originalDensity);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
