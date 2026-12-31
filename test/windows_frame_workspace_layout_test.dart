// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  const name='Studio reference – secondary reading room frame';
  for(final language in ['en','ar'])testWidgets('Windows frame workspace confirmation identifies target and keeps actions reachable ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1000,720);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final applied=<Object?>[];var hardware='skipper';
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':hardware,'presets':'{}','appearance':'Light',
          'animationMode':'Off','languageCode':language,'workspaces':jsonEncode({name:{'model':'ringlet'}})};
        case 'openWorkspace':applied.add(call.arguments);hardware='ringlet';return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null,initialCategory:'frame')));
    await tester.pumpAndSettle();
    // The settings task is busy while the dialog is open; advance its
    // bounded transitions without waiting for the repeating busy indicator.
    Future<void> settle()async{
      await tester.pump();await tester.pump(const Duration(milliseconds:350));await tester.pump();
    }
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await settle();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await settle();
    }
    final row=find.widgetWithText(ListTile,name);
    final model=(tester.widget<ListTile>(row).subtitle as Text).data;
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final detail=find.byKey(const ValueKey('windows-frame-workspace-model'));
    final apply=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Apply')));
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    Future<void> open()async{
      await tap(row);
      expect(dialog,findsOneWidget);
      expect(tester.widget<Text>(detail).data,model);
      expect(find.descendant(of:dialog,matching:find.text(name)),findsOneWidget);
      expect(find.descendant(of:dialog,matching:find.text(app.tr('Replace active frame settings and calibration with this workspace?'))),findsOneWidget);
      expect(applied,isEmpty);
    }
    await open();expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);await settle();
    expect(dialog,findsNothing);expect(applied,isEmpty);expect(hardware,'skipper');
    await open();
    tester.view.physicalSize=const Size(500,320);tester.platformDispatcher.textScaleFactorTestValue=2;
    await settle();expect(tester.takeException(),isNull);
    await tester.ensureVisible(apply);await settle();expect(apply.hitTestable(),findsOneWidget);
    await tap(cancel);expect(dialog,findsNothing);expect(applied,isEmpty);expect(hardware,'skipper');
    tester.view.physicalSize=const Size(1000,720);tester.platformDispatcher.textScaleFactorTestValue=1;
    await settle();
    await open();await tap(apply);
    expect(dialog,findsNothing);expect(applied,[name]);expect(hardware,'ringlet');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
  testWidgets('Android frame workspace activation retains its original confirmation',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final applied=<Object?>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','animationMode':'Off',
        'workspaces':jsonEncode({name:{'model':'ringlet'}})};
      if(call.method=='openWorkspace'){applied.add(call.arguments);return true;}
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
      home:const app.Workspace(null,null,initialCategory:'frame')));
    await tester.pumpAndSettle();
    final row=find.widgetWithText(ListTile,name);
    await tester.ensureVisible(row);await tester.pump();await tester.tap(row);
    await tester.pump();await tester.pump(const Duration(milliseconds:350));
    expect(find.byType(AlertDialog),findsOneWidget);
    expect(find.byKey(const ValueKey('windows-frame-workspace-model')),findsNothing);
    await tester.tap(find.widgetWithText(TextButton,'Cancel'));await tester.pump();
    await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
    expect(applied,isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
