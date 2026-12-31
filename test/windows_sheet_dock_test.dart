// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows test sheet keeps artwork and crop coordinates stable across dock layouts ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    addTearDown(()=>app.selectAppLanguage('en'));
    app.selectAppLanguage(language);
    tester.view.physicalSize=const Size(1280,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng(),requests=<Map>[];
    final pending=Completer<Uint8List?>();
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':'skipper','presets':'{}','animationMode':'Off','languageCode':language};
        case 'sheet':requests.add(Map.of(call.arguments as Map));return requests.length==1?pending.future:png;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    const catalog={'Profile':['Default'],'Color':['Off','Skipper'],'Dither':['Profile default'],
      'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:app.Workspace(null,png,catalog:catalog,initialCategory:'editor')));
    await tester.pumpAndSettle();
    final entry=find.widgetWithText(ListTile,app.tr('Six-way test sheet'));
    if(entry.evaluate().isEmpty)await tester.scrollUntilVisible(entry,130,scrollable:find.byType(Scrollable).last);
    await tester.ensureVisible(entry);await tester.pumpAndSettle();
    expect(entry.hitTestable(),findsOneWidget);await tester.tap(entry);await tester.pumpAndSettle();
    final page=find.byType(app.CropSheet);
    final wide=find.byKey(const ValueKey('windows-sheet-wide'));
    final narrow=find.byKey(const ValueKey('windows-sheet-narrow'));
    final coords=find.byKey(const ValueKey('windows-sheet-coordinates'));
    final artwork=find.descendant(of:page,matching:find.byType(Image));
    final action=find.descendant(of:page,matching:find.widgetWithText(FilledButton,app.tr('Build sheet')));
    expect(wide,findsOneWidget);expect(narrow,findsNothing);
    expect(tester.getRect(artwork).overlaps(tester.getRect(action)),isFalse);
    expect(tester.getSize(artwork).height,greaterThan(500));
    expect(tester.widget<Text>(coords).data,'X 304   Y 560');
    expect(tester.widget<Text>(coords).textDirection,TextDirection.ltr);
    expect(requests,isEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(coords).data,'X 305   Y 570');
    tester.view.physicalSize=const Size(640,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(narrow,findsOneWidget);expect(wide,findsNothing);expect(tester.takeException(),isNull);
    expect(tester.widget<Text>(coords).data,'X 305   Y 570');
    expect(tester.getRect(action).top,greaterThanOrEqualTo(tester.getRect(artwork).bottom));
    expect(tester.getSize(artwork).height,greaterThan(120));
    expect(action.hitTestable(),findsOneWidget);
    final imageRect=tester.getRect(artwork),actionRect=tester.getRect(action);
    await tester.tap(action);await tester.tap(action);await tester.pumpAndSettle();
    expect(requests,[{'x':305,'y':570}]);
    final progress=find.descendant(of:page,matching:find.widgetWithText(FilledButton,app.tr('Rendering six tiles…')));
    expect(tester.getRect(progress),actionRect);
    expect(tester.getRect(artwork),imageRect);
    await tester.tapAt(tester.getTopLeft(artwork)+const Offset(8,8));await tester.pumpAndSettle();
    expect(tester.widget<Text>(coords).data,'X 305   Y 570');
    pending.complete(null);await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    tester.view.physicalSize=const Size(1280,850);
    await tester.pumpAndSettle();
    expect(wide,findsOneWidget);expect(tester.widget<Text>(coords).data,'X 305   Y 570');
    await tester.tapAt(tester.getTopLeft(artwork)+const Offset(8,8));await tester.pumpAndSettle();
    expect(tester.widget<Text>(coords).data,'X 0   Y 0');
    expect(action.hitTestable(),findsOneWidget);await tester.tap(action);await tester.pumpAndSettle();
    expect(requests,[{'x':305,'y':570},{'x':0,'y':0}]);expect(find.byType(app.Review),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
