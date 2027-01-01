// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  Finder by(String key)=>find.byKey(ValueKey(key));
  for(final (lang,ratio,density) in [
    ('en',1.25,VisualDensity.standard),('ar',2.0,const VisualDensity(horizontal:-1,vertical:-1)),
  ])testWidgets('Windows diagnostics export stays explicit and reachable ($lang)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    app.selectAppLanguage(lang);
    addTearDown((){debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');});
    tester.view.devicePixelRatio=ratio;
    tester.view.physicalSize=const Size(1440,960)*ratio;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final calls=<MethodCall>[];
    Completer<bool?>? pending;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call);
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Light',
        'animationMode':'Off'};
      if(call.method=='exportDiagnostics'){
        pending=Completer<bool?>();return pending!.future;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light).copyWith(visualDensity:density),
      builder:(_,child)=>Directionality(textDirection:lang=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    final search=by('settings-search');
    final row=by('windows-diagnostics-export-row'),title=by('windows-diagnostics-export-title');
    final action=by('desktop-export-diagnostics');
    await tester.enterText(search,app.tr('Desktop diagnostics'));await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile,app.tr('Desktop diagnostics')),findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pumpAndSettle();
    await tester.ensureVisible(action);await tester.pumpAndSettle();
    expect(action.hitTestable(),findsOneWidget);
    expect(tester.widget<OutlinedButton>(action).child,isA<Text>());
    expect((tester.widget<OutlinedButton>(action).child as Text).data,app.tr('Save to file'));
    expect(tester.getSize(action).height,greaterThanOrEqualTo(density.vertical<0?34:38));
    final a=tester.getRect(action),t=tester.getRect(title);
    expect(lang=='ar'?t.left-a.right:a.left-t.right,greaterThanOrEqualTo(8));
    expect((a.center.dy-t.center.dy).abs(),lessThan(2));
    expect(tester.getRect(row).contains(a.center),isTrue);
    expect(calls.map((c)=>c.method),['settings']);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    tester.view.physicalSize=const Size(490,420)*ratio;
    await tester.pumpAndSettle();
    await tester.ensureVisible(action);await tester.pumpAndSettle();
    expect(action.hitTestable(),findsOneWidget);
    expect(tester.getRect(action).top-tester.getRect(title).bottom,greaterThanOrEqualTo(8));
    expect(tester.getRect(row).contains(tester.getRect(action).center),isTrue);
    expect(tester.takeException(),isNull);
    expect(calls.map((c)=>c.method),['settings']);
    final report=DesktopWorker.instance.diagnostics.exportReport;
    await tester.tap(action);await tester.pump();
    expect(calls.last.method,'exportDiagnostics');expect(calls.last.arguments,report);
    expect(tester.widget<OutlinedButton>(action).onPressed,isNull);
    pending!.complete(null);await tester.pumpAndSettle();
    expect(tester.widget<OutlinedButton>(action).onPressed,isNotNull);
    tester.platformDispatcher.textScaleFactorTestValue=1;
    tester.view.physicalSize=const Size(1440,960)*ratio;await tester.pumpAndSettle();
    await tester.ensureVisible(action);await tester.pumpAndSettle();
    await tester.tap(action);await tester.pump();
    expect(calls.last.arguments,report);
    pending!.complete(true);await tester.pumpAndSettle();
    expect(calls.map((c)=>c.method),['settings','exportDiagnostics','exportDiagnostics']);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });

  testWidgets('Android Settings has no desktop diagnostics export control',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Light','animationMode':'Off'};
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
      home:const app.Workspace(null,null,initialCategory:'editor')));
    await tester.pumpAndSettle();
    expect(by('desktop-export-diagnostics'),findsNothing);
    expect(find.text(app.tr('Desktop diagnostics')),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
