// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows project retention form stays readable and safely opt-in at large text ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1200,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    int limit=0;
    final writes=<int>[],methodCalls=<String>[];
    bool exited=false,overlap=false;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      methodCalls.add(call.method);
      switch(call.method){
        case 'settings':return {'hardware':'skipper','presets':'{}','projectLimit':limit,
          'languageCode':language,'animationMode':'Full'};
        case 'setProjectLimit':limit=call.arguments as int;writes.add(limit);overlap=overlap||!exited;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null,initialCategory:'library')));
    await tester.pumpAndSettle();
    final entry=find.widgetWithText(ListTile,app.tr('Auto-delete old projects'));
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final input=find.byKey(const ValueKey('project-limit-input'));
    final save=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,app.tr('Save')));
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    final turnOff=find.descendant(of:dialog,matching:find.widgetWithText(OutlinedButton,app.tr('Turn off')));
    final warning=find.descendant(of:dialog,matching:find.text(app.tr(
      'Older projects move to Recently deleted for seven days. Favourites, original photos and Sent are excluded.')));
    Future<void> tap(Finder target)async{
      if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,125,scrollable:find.byType(Scrollable).last);
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await tester.pumpAndSettle();
    }
    Future<void> open()async{
      await tap(entry);expect(dialog,findsOneWidget);
      exited=false;ModalRoute.of(tester.element(dialog))!.completed.then((_)=>exited=true);
    }
    await open();expect(warning,findsOneWidget);expect(turnOff,findsNothing);
    expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
    final editable=find.descendant(of:input,matching:find.byType(EditableText));
    expect(tester.widget<EditableText>(editable).textDirection,TextDirection.ltr);
    tester.view.physicalSize=const Size(480,430);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    await tester.ensureVisible(input);await tester.pumpAndSettle();await tester.enterText(input,'10001');
    await tap(save);
    final error=find.descendant(of:dialog,matching:find.text(app.tr('Enter a number from 1 to 10000')));
    expect(error,findsOneWidget);expect(limit,0);expect(writes,isEmpty);
    await tester.ensureVisible(input);await tester.pumpAndSettle();await tester.enterText(input,'50');
    await tap(cancel);expect(writes,isEmpty);
    tester.view.physicalSize=const Size(1200,850);tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();await open();
    await tester.enterText(input,'50');
    await tap(save);expect(writes,[50]);expect(limit,50);expect(overlap,isFalse);
    await open();expect(turnOff,findsOneWidget);
    await tester.enterText(input,'25');
    tester.view.physicalSize=const Size(500,480);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.widget<EditableText>(editable).controller.text,'25');
    await tap(cancel);expect(writes,[50]);expect(limit,50);
    tester.view.physicalSize=const Size(1200,850);tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();await open();await tap(turnOff);
    expect(writes,[50,0]);expect(limit,0);expect(overlap,isFalse);
    expect(methodCalls.where((m)=>m=='removeProject'),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
