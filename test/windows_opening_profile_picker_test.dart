// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows default profile groups looks and built-in profiles with reachable Cancel ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1200,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const catalog={'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
      'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
    const name='Evening on the coast with warm highlights and cool shadows';
    final recipe={'Profile':0,'Color':1,'Brightness':12};
    final current=app.editorDefaults(1),before=Map.of(current);
    String preference='Anime';
    final writes=<String>[];
    bool exited=false,overlap=false;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return catalog;
        case 'settings':return {'hardware':'skipper','presets':jsonEncode({name:recipe}),
          'defaultProfile':preference,'languageCode':language,'animationMode':'Full'};
        case 'setDefaultProfile':preference=call.arguments as String;writes.add(preference);
          overlap=overlap||!exited;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:app.Workspace(current,null,catalog:catalog,initialCategory:'editor')));
    await tester.pumpAndSettle();
    final entry=find.widgetWithText(ListTile,app.tr('Default profile'));
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final look=find.byKey(const ValueKey('windows-opening-profile-look:$name'));
    final anime=find.byKey(const ValueKey('windows-opening-profile-Anime'));
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await tester.pumpAndSettle();
    }
    Future<void> open()async{
      await tap(entry);expect(dialog,findsOneWidget);
      exited=false;ModalRoute.of(tester.element(dialog))!.completed.then((_)=>exited=true);
    }
    await open();
    expect(find.descendant(of:dialog,matching:find.text(app.tr('Saved looks'))),findsOneWidget);
    expect(tester.widget<RadioListTile<String>>(anime).groupValue,'Anime');
    expect(tester.widget<RadioListTile<String>>(anime).selected,isTrue);
    expect(tester.getRect(look).left,closeTo(tester.getRect(anime).left,.01));
    expect(tester.getRect(look).right,closeTo(tester.getRect(anime).right,.01));
    tester.view.physicalSize=const Size(440,420);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    final cancel=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    await tap(cancel);
    expect(writes,isEmpty);expect(preference,'Anime');expect(current,before);
    tester.view.physicalSize=const Size(1200,850);tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();await open();
    tester.view.physicalSize=const Size(560,520);
    tester.platformDispatcher.textScaleFactorTestValue=2;await tester.pumpAndSettle();
    final label=find.descendant(of:look,matching:find.text(name));
    expect(tester.widget<Text>(label).maxLines,isNull);
    expect(tester.getSize(label).height,greaterThan(32));
    await tap(look);
    expect(exited,isTrue);expect(overlap,isFalse);
    expect(writes,['look:$name']);expect(current,before);
    tester.view.physicalSize=const Size(1200,850);tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();await open();
    expect(tester.widget<RadioListTile<String>>(look).selected,isTrue);
    expect(tester.widget<RadioListTile<String>>(anime).selected,isFalse);
    await tap(cancel);expect(writes,hasLength(1));expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
