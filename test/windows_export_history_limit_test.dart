// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows export history limit uses a readable desktop picker and explicit Cancel ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1200,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var limit=24;
    final writes=<int>[];
    bool exited=false,overlap=false;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':'skipper','presets':'{}','sentLimit':limit,
          'languageCode':language,'animationMode':'Full'};
        case 'sentLimit':limit=call.arguments as int;writes.add(limit);overlap=overlap||!exited;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null,initialCategory:'library')));
    await tester.pumpAndSettle();
    final entry=find.widgetWithText(ListTile,app.tr('Export history limit'));
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    Finder choice(int n)=>find.byKey(ValueKey('windows-sent-limit-$n'));
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    Future<void> tap(Finder target)async{
      if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,125,scrollable:find.byType(Scrollable).last);
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await tester.pumpAndSettle();
    }
    Future<void> open()async{
      await tap(entry);expect(dialog,findsOneWidget);
      expect(find.descendant(of:dialog,matching:find.text(app.tr('Export history limit'))),findsOneWidget);
      exited=false;ModalRoute.of(tester.element(dialog))!.completed.then((_)=>exited=true);
      final radios=find.descendant(of:dialog,matching:find.byType(RadioListTile<int>));
      expect(tester.widgetList<RadioListTile<int>>(radios).map((x)=>x.value),[12,24,48,100,0]);
    }
    await open();
    expect(tester.widget<RadioListTile<int>>(choice(24)).selected,isTrue);
    expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
    expect(tester.getRect(choice(12)).left,closeTo(tester.getRect(choice(100)).left,.01));
    expect(tester.getRect(choice(12)).right,closeTo(tester.getRect(choice(100)).right,.01));
    tester.view.physicalSize=const Size(440,370);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    await tap(cancel);expect(writes,isEmpty);expect(limit,24);
    tester.view.physicalSize=const Size(1200,850);tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();await open();
    tester.view.physicalSize=const Size(500,440);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    await tap(choice(0));expect(writes,[0]);expect(exited,isTrue);expect(overlap,isFalse);expect(limit,0);
    tester.view.physicalSize=const Size(1200,850);tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();await open();
    expect(tester.widget<RadioListTile<int>>(choice(0)).selected,isTrue);
    await tap(choice(100));expect(writes,[0,100]);expect(limit,100);expect(overlap,isFalse);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
