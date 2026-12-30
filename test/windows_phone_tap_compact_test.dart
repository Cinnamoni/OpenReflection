// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final size in [const Size(480,320),const Size(320,240)])
  testWidgets('Windows phone tap can pair, scroll and close in a compact window ($size)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=size;tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    tester.platformDispatcher.accessibilityFeaturesTestValue=const FakeAccessibilityFeatures(disableAnimations:true);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    const secret='0123456789abcdefghij_-';
    final calls=<String>[];
    String status='Waiting for phone tap (90 seconds)';
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      return switch(call.method){
        'tapPaired'=>false,'tapAddresses'=>'192.168.0.10','tapPair'=>secret,
        'tapStatus'=>status,_=>true,
      };
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
      home:Scaffold(body:Builder(builder:(ctx)=>TextButton(onPressed:()=>app.showPhoneTap(ctx),child:const Text('Open'))))));
    await tester.tap(find.text('Open'));await tester.pumpAndSettle();
    expect(tester.takeException(),isNull,reason:'Pairing dialog must fit a short window');
    Future<void> tap(String label)async{
      final item=find.text(label);
      await tester.ensureVisible(item);await tester.pumpAndSettle();
      expect(item.hitTestable(),findsOneWidget);await tester.tap(item);await tester.pump();
    }
    await tap('Pair and wait for tap');await tester.pump(const Duration(milliseconds:250));
    expect(calls,containsAllInOrder(['tapPair','tapStartFast','tapStatus']));
    expect(tester.takeException(),isNull,reason:'Waiting dialog must fit a short window');
    final dialog=find.byType(Dialog);
    final scroll=find.descendant(of:dialog,matching:find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Enter manually'),90,scrollable:scroll,maxScrolls:30);
    expect(find.text('Enter manually').hitTestable(),findsOneWidget);
    await tap('Enter manually');await tester.pump(const Duration(milliseconds:250));
    await tester.scrollUntilVisible(find.text(secret),90,scrollable:scroll,maxScrolls:30);
    expect(find.text(secret),findsOneWidget);
    expect(tester.takeException(),isNull);
    status='Frame accepted the photo. Check the display.';
    await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
    expect(tester.takeException(),isNull,reason:'Completed dialog must fit a short window');
    await tap('Done');await tester.pumpAndSettle();
    expect(calls.last,'tapStop');expect(dialog,findsNothing);
    status='Waiting for phone tap (90 seconds)';
    await tap('Open');await tester.pumpAndSettle();
    await tap('Pair and wait for tap');await tester.pump(const Duration(milliseconds:250));
    await tap('Stop and close');await tester.pumpAndSettle();
    expect(calls.where((call)=>call=='tapStop').length,2);
    expect(dialog,findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('Android phone-tap remains usable in a magnified short viewport',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(360,400);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    tester.platformDispatcher.accessibilityFeaturesTestValue=const FakeAccessibilityFeatures(disableAnimations:true);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    const pair='openreflection:tap:1:192.168.0.10:0123456789abcdefghij_-';
    final calls=<String>[];
    String status='Tap Skipper now';
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      return switch(call.method){
        'tapPaired'=>false,'tapScan'=>pair,'tapStatus'=>status,_=>true,
      };
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:Scaffold(body:Builder(builder:(ctx)=>TextButton(onPressed:()=>app.showPhoneTap(ctx),child:const Text('Open'))))));
    Future<void> tap(String label)async{
      final item=find.text(label);
      await tester.ensureVisible(item);await tester.pumpAndSettle();
      expect(item.hitTestable(),findsOneWidget);await tester.tap(item);await tester.pump();
    }
    await tap('Open');await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    await tap('Scan QR code');await tester.pumpAndSettle();
    expect(find.text('Check your PC'),findsOneWidget);
    await tap('Start NFC');await tester.pump(const Duration(milliseconds:250));
    expect(calls,containsAllInOrder(['tapScan','tapStart','tapStatus']));
    expect(tester.takeException(),isNull);
    status='Tap sent. Check Windows for progress.';
    await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
    expect(find.text('Tap sent to Windows'),findsOneWidget);
    await tap('Done');await tester.pumpAndSettle();
    expect(calls.last,'tapStop');expect(find.byType(Dialog),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
