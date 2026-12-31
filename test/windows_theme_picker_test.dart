// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows shared theme picker stays readable at double text ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    final prior=app.appearance.value;app.appearance.value='Dark';addTearDown(()=>app.appearance.value=prior);
    tester.view.physicalSize=const Size(1200,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    String saved='Dark';final writes=<String>[];
    bool exited=false,overlap=false;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':'skipper','presets':'{}','languageCode':language,
          'appearance':saved,'animationMode':'Full'};
        case 'setAppearance':saved=call.arguments as String;writes.add(saved);overlap=overlap||!exited;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null,initialCategory:'appearance')));
    await tester.pumpAndSettle();
    final entry=find.widgetWithText(ListTile,app.tr('Theme'));
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    Finder choice(String mode)=>find.byKey(ValueKey('windows-theme-$mode'));
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    Future<void> tap(Finder target)async{
      if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,125,scrollable:find.byType(Scrollable).last);
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    Future<void> open()async{
      await tap(entry);expect(dialog,findsOneWidget);
      exited=false;ModalRoute.of(tester.element(dialog))!.completed.then((_)=>exited=true);
      expect(find.descendant(of:dialog,matching:find.byType(ListTile)),findsNWidgets(3));
      expect(choice('System'),findsNothing);
      expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
    }
    await open();
    expect(tester.widget<ListTile>(choice('Dark')).selected,isTrue);
    expect(tester.getRect(choice('Dark')).left,closeTo(tester.getRect(choice('OLED')).left,.01));
    expect(tester.getRect(choice('Dark')).right,closeTo(tester.getRect(choice('OLED')).right,.01));
    tester.view.physicalSize=const Size(440,350);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    await tap(cancel);expect(writes,isEmpty);expect(app.appearance.value,'Dark');
    tester.view.physicalSize=const Size(1200,850);tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();await open();
    tester.view.physicalSize=const Size(460,400);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    await tap(choice('OLED'));expect(writes,['OLED']);expect(exited,isTrue);expect(overlap,isFalse);
    expect(app.appearance.value,'OLED');
    tester.view.physicalSize=const Size(1200,850);tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();await open();
    expect(tester.widget<ListTile>(choice('OLED')).selected,isTrue);
    await tap(choice('Dark'));expect(writes,['OLED','Dark']);expect(overlap,isFalse);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');app.appearance.value=prior;
  });
}
