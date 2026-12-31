// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows export look picker keeps names and Cancel reachable at 200% text ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);
    tester.view.physicalSize=const Size(1100,820);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const catalog={'Profile':['Default'],'Color':['Off','Skipper'],'Dither':['Profile default'],
      'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
    const recipe={'Profile':0,'Color':1,'Dither':0,'Texture':0,'Filter':0,'Brightness':12};
    const longName='Evening sky with pale cloud and warm shadows';
    final saved=jsonEncode({'Warm proof':recipe,longName:{...recipe,'Brightness':21},'Other proof':recipe});
    final exported=<Map>[],writes=<String>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'hardware':'skipper','presets':saved,'animationMode':'Off','languageCode':language};
        case 'exportLook':exported.add(jsonDecode(call.arguments as String) as Map);return true;
        case 'presets':writes.add(call.method);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null,catalog:catalog,initialCategory:'looks')));
    await tester.pumpAndSettle();
    // Settings keeps its busy progress indicator running while the
    // chooser is open; allow the route/layout to settle without waiting
    // for that intentionally ongoing animation to end.
    Future<void> settle()async{
      await tester.pump();await tester.pump(const Duration(milliseconds:350));await tester.pump();
    }
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await settle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await settle();
    }
    final entry=find.widgetWithText(ListTile,app.tr('Export .orlook'));
    final modal=find.byKey(const ValueKey('windows-form-dialog'));
    final one=find.byKey(const ValueKey('windows-export-look-Warm proof'));
    final two=find.byKey(const ValueKey('windows-export-look-$longName'));
    await tap(entry);
    expect(modal,findsOneWidget);
    final r1=tester.getRect(one),r2=tester.getRect(two);
    expect(r1.left,r2.left);expect(r1.right,r2.right);
    expect(r2.top-r1.bottom,closeTo(8,.01));
    tester.view.physicalSize=const Size(420,340);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await settle();expect(tester.takeException(),isNull);
    final cancel=find.descendant(of:modal,matching:find.widgetWithText(TextButton,app.tr('Cancel')));
    await tap(cancel);await tester.pumpAndSettle();expect(exported,isEmpty);expect(writes,isEmpty);
    tester.view.physicalSize=const Size(1100,820);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();await tap(entry);
    tester.view.physicalSize=const Size(420,340);tester.platformDispatcher.textScaleFactorTestValue=2;
    await settle();
    final name=find.descendant(of:two,matching:find.text(longName));
    expect(tester.widget<Text>(name).maxLines,isNull);
    expect(tester.getSize(name).height,greaterThan(32));
    await tap(two);await tester.pumpAndSettle();
    expect(exported,[{'format':'orlook-1','name':longName,'settings':{...recipe,'Brightness':21}}]);
    expect(writes,isEmpty);expect(modal,findsNothing);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
