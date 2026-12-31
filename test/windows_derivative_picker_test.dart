// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows derivative picker preserves unavailable preference, selection IDs and large text ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1200,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const choices=['Automatic','Skipper','Ideal','Skipper Refined'];
    var preferred='Imported',base='Skipper';
    final writes=<String>[];
    bool exited=false,overlap=false;
    final current=<String,num>{'Color':18,'Profile':0,'Brightness':12},before=Map.of(current);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':'skipper','presets':'{}','measured':false,
          'privatePlus':false,'derivativeBasePreference':preferred,'derivativeBase':base,
          'derivativeBaseOptions':choices,'animationMode':'Full','languageCode':language};
        case 'setDerivativeBase':
          preferred=call.arguments as String;base=preferred=='Automatic'?'Skipper':preferred;
          writes.add(preferred);overlap=overlap||!exited;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:app.Workspace(current,null,initialCategory:'tables')));
    await tester.pumpAndSettle();
    final entry=find.byKey(const ValueKey('derivative-base-setting'));
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    Finder choice(String id)=>find.byKey(ValueKey('windows-derivative-base-$id'));
    final automatic=choice('Automatic'),quality=choice('Ideal'),balanced=choice('Skipper Refined');
    final fallback=app.trFormat('Selected base unavailable. Using {table} instead.',
      {'table':app.catalogDisplayName('Color','Skipper')});
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await tester.pumpAndSettle();
    }
    Future<void> open()async{
      await tap(entry);expect(dialog,findsOneWidget);
      exited=false;ModalRoute.of(tester.element(dialog))!.completed.then((_)=>exited=true);
      final radios=find.descendant(of:dialog,matching:find.byType(RadioListTile<String>));
      expect(tester.widgetList<RadioListTile<String>>(radios).map((x)=>x.value),choices);
      expect(choice('Imported'),findsNothing);
    }
    await open();
    expect(find.descendant(of:dialog,matching:find.text(fallback)),findsOneWidget);
    expect(tester.widget<RadioListTile<String>>(automatic).selected,isTrue);
    expect(tester.getRect(quality).left,closeTo(tester.getRect(balanced).left,.01));
    expect(tester.getRect(quality).right,closeTo(tester.getRect(balanced).right,.01));
    tester.view.physicalSize=const Size(440,420);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    await tap(cancel);expect(writes,isEmpty);expect(preferred,'Imported');expect(current,before);
    tester.view.physicalSize=const Size(1200,850);tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();await open();
    tester.view.physicalSize=const Size(560,520);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    await tap(quality);
    expect(writes,['Ideal']);expect(exited,isTrue);expect(overlap,isFalse);expect(current,before);
    tester.view.physicalSize=const Size(1200,850);tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();await open();
    expect(find.descendant(of:dialog,matching:find.text(fallback)),findsNothing);
    expect(tester.widget<RadioListTile<String>>(quality).selected,isTrue);
    await tap(quality);expect(writes,['Ideal'],reason:'Reselecting the unchanged parent is a no-op');
    // A selected non-toggleable radio stays selected and does not pop.
    expect(dialog,findsOneWidget);
    await tap(automatic);
    expect(writes,['Ideal','Automatic']);expect(base,'Skipper');
    expect(current,before);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
