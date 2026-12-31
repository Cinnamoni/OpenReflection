// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows Library Sync keeps address and history actions reachable at enlarged text ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(900,720);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    app.selectAppLanguage(language);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[],starts=<Object?>[],reimports=<Object?>[];
    String phase='idle';
    const lineage='project/12345678901234567890';
    const copy='project/23456789012345678901';
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'tapPaired':return true;
        case 'tapAddresses':return '192.168.0.10, 192.168.0.22';
        case 'librarySyncStart':starts.add(call.arguments);phase='waiting';return true;
        case 'librarySyncStatus':return {'phase':phase,'imported':2,'sent':1,'skipped':0,'conflicts':1};
        case 'librarySyncHistory':return jsonEncode(phase=='success'?[
          {'outcome':'success','date':1700000000000},
          {'outcome':'conflict','lineage':lineage,'local':copy,'date':1700000000000},
          {'outcome':'suppressed','lineage':lineage,'date':1700000000000},
        ]:[]);
        case 'librarySyncAllowReimport':reimports.add(call.arguments);return true;
        case 'librarySyncDismiss':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    String? reviewed;
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(context,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()async{
        reviewed=await app.showLibrarySync(context,conserveMotion:true);
      },child:const Text('Open'))))));
    await tester.tap(find.text('Open'));await tester.pumpAndSettle();
    final status=find.byKey(const ValueKey('windows-library-sync-status'));
    final address=find.byKey(const ValueKey('windows-library-sync-address'));
    final start=find.widgetWithText(FilledButton,app.tr('Sync now'));
    final modal=find.byKey(const ValueKey('windows-form-dialog'));
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    expect(status,findsOneWidget);expect(modal,findsOneWidget);
    expect(tester.getRect(status).left,closeTo(tester.getRect(address).left,.01));
    expect(tester.getRect(status).right,closeTo(tester.getRect(address).right,.01));
    expect(find.text(app.tr('PC address')),findsOneWidget);
    await tap(address);
    await tap(find.text('192.168.0.22').hitTestable().last);
    expect(starts,isEmpty);
    tester.view.physicalSize=const Size(420,390);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    await tester.ensureVisible(start);await tester.pumpAndSettle();
    expect(start.hitTestable(),findsOneWidget);
    await tester.tap(start);await tester.pump();await tester.pump(const Duration(milliseconds:50));
    expect(starts,['192.168.0.22']);
    expect(find.text(app.tr('Waiting for Android')),findsOneWidget);
    phase='success';
    await tester.pump(const Duration(milliseconds:750));await tester.pumpAndSettle();
    expect(find.text(app.tr('Sync complete')),findsWidgets);
    expect(tester.takeException(),isNull);
    final restore=find.widgetWithText(TextButton,app.tr('Allow reimport'));
    await tap(restore);
    final confirm=find.widgetWithText(FilledButton,app.tr('Allow reimport'));
    expect(confirm,findsOneWidget);
    await tap(find.widgetWithText(TextButton,app.tr('Cancel')));
    expect(reimports,isEmpty);
    final review=find.byTooltip(app.tr('Review copy'));
    await tester.ensureVisible(review);await tester.pumpAndSettle();
    expect(review.hitTestable(),findsOneWidget);
    await tester.tap(review);await tester.pumpAndSettle();
    expect(reviewed,copy);
    expect(calls.last,'librarySyncDismiss');
    expect(starts,hasLength(1));
    expect(reimports,isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
