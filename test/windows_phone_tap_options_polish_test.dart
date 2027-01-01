// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows NFC remote aligns address and desktop actions and keeps cancellation reachable ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);
    tester.view.physicalSize=const Size(900,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue=const FakeAccessibilityFeatures(disableAnimations:true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final calls=<MethodCall>[];
    String status='Waiting for phone tap (90 seconds)';
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call);
      return switch(call.method){
        'tapPaired'=>true,'tapAddresses'=>'192.168.0.10, 192.168.0.22',
        'settings'=>{'fast':false},'tapStatus'=>status,_=>true,
      };
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:Scaffold(body:Builder(builder:(ctx)=>TextButton(onPressed:()=>app.showPhoneTap(ctx,conserveMotion:true),
        child:const Text('Open'))))));
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    await tap(find.text('Open'));
    final primary=find.widgetWithText(FilledButton,app.tr('Wait for tap'));
    final close=find.widgetWithText(TextButton,app.tr('Close'));
    final actions=find.byKey(const ValueKey('windows-tap-actions'));
    expect(actions,findsOneWidget);
    final c=tester.getRect(close),p=tester.getRect(primary);
    expect(c.center.dy,closeTo(p.center.dy,.01));
    if(language=='en')expect(p.left-c.right,closeTo(8,.01));
    else expect(c.left-p.right,closeTo(8,.01));
    await tap(find.text(app.tr('Transfer options')));
    final field=find.byKey(const ValueKey('windows-tap-address'));
    expect(field,findsOneWidget);expect(find.text(app.tr('PC address')),findsOneWidget);
    await tap(field);await tap(find.text('192.168.0.22').hitTestable().last);
    expect(calls.where((c)=>c.method=='tapStart'),isEmpty);
    await tap(find.text(app.tr('Forget pairing')));
    expect(find.byKey(const ValueKey('windows-form-dialog')),findsOneWidget);
    await tap(find.widgetWithText(TextButton,app.tr('Cancel')));
    expect(calls.where((c)=>c.method=='tapForget'),isEmpty);
    tester.view.physicalSize=const Size(390,340);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    expect(actions,findsNothing);
    await tester.ensureVisible(primary);await tester.pumpAndSettle();
    expect(primary.hitTestable(),findsOneWidget);
    await tester.tap(primary);await tester.pump(const Duration(milliseconds:250));
    expect(calls.where((c)=>c.method=='tapStart').single.arguments,'192.168.0.22');
    final stop=find.widgetWithText(TextButton,app.tr('Stop and close'));
    await tap(stop);
    expect(calls.where((c)=>c.method=='tapStop'),hasLength(1));
    final count=calls.length;
    await tester.pump(const Duration(milliseconds:800));await tester.pumpAndSettle();
    expect(calls.length,count,reason:'No status polling may continue after dismissal');
    expect(calls.last.method,'tapStop');
    expect(calls.where((c)=>c.method=='tapForget'),isEmpty);
    expect(find.byType(Dialog),findsNothing);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
  for(final language in ['en','ar'])
    testWidgets('Windows phone Bluetooth route keeps its options and recovery guidance distinct ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
      tester.view.physicalSize=const Size(900,740);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.accessibilityFeaturesTestValue=const FakeAccessibilityFeatures(disableAnimations:true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final calls=<MethodCall>[];
      String status='Waiting for phone tap (90 seconds)';
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call);
        return switch(call.method){
          'tapPaired'=>true,'tapAddresses'=>'192.168.0.10',
          'settings'=>{'fast':false},'tapStatus'=>status,_=>true,
        };
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
        home:Scaffold(body:Builder(builder:(ctx)=>TextButton(onPressed:()=>app.showPhoneTap(ctx,conserveMotion:true),
          child:const Text('Open'))))));
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
        await tester.tap(target);await tester.pumpAndSettle();
      }
      await tap(find.text('Open'));await tap(find.text(app.tr('Transfer options')));
      final route=find.byKey(const ValueKey('windows-tap-phone-bluetooth'));
      final group=find.byKey(const ValueKey('windows-tap-option-actions'));
      final fast=find.widgetWithText(SwitchListTile,app.tr('Fast Bluetooth transfer'));
      expect(tester.widget<SwitchListTile>(route).value,isFalse);expect(fast,findsOneWidget);
      expect(group,findsOneWidget);
      await tap(route);
      expect(tester.widget<SwitchListTile>(route).value,isTrue);expect(fast,findsNothing);
      final summary=find.byKey(const ValueKey('windows-connection-summary'));
      expect(tester.widget<Text>(summary).data,contains(app.tr('Phone')));
      expect(calls.where((c)=>c.method.startsWith('tapStart')),isEmpty);
      tester.view.physicalSize=const Size(390,340);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      expect(group,findsOneWidget,reason:'Expanded options survive the short-window fallback');
      final refresh=find.descendant(of:group,matching:find.text(app.tr('Refresh addresses')));
      await tester.ensureVisible(refresh);await tester.pumpAndSettle();
      expect(refresh.hitTestable(),findsOneWidget);expect(tester.takeException(),isNull);
      final primary=find.widgetWithText(FilledButton,app.tr('Wait for tap'));
      await tester.ensureVisible(primary);await tester.pumpAndSettle();
      await tester.tap(primary);await tester.pump(const Duration(milliseconds:250));
      expect(calls.where((c)=>c.method=='tapStartPhone').single.arguments,'192.168.0.10');
      expect(calls.where((c)=>c.method=='tapStart'||c.method=='tapStartFast'),isEmpty);
      status='Transfer stopped. Check the frame, phone Bluetooth and Wi-Fi. Both apps need phone transfer support.';
      await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
      final panel=find.byKey(const ValueKey('windows-connection-panel'));
      expect(find.descendant(of:panel,matching:find.text(app.tr('Keep the Android remote open near Skipper and stay connected to Wi-Fi.'))),findsOneWidget);
      expect(find.text(app.tr('Check Wi-Fi and Bluetooth. If sending stalls, turn off Fast Bluetooth transfer in Transfer options.')),findsNothing);
      status='Waiting for phone tap (90 seconds)';
      final retry=find.widgetWithText(FilledButton,app.tr('Try again'));
      await tester.ensureVisible(retry);await tester.pumpAndSettle();await tester.tap(retry);
      await tester.pump(const Duration(milliseconds:250));
      expect(calls.where((c)=>c.method=='tapStartPhone'),hasLength(2));
      await tap(find.widgetWithText(TextButton,app.tr('Stop and close')));
      expect(find.byType(Dialog),findsNothing);
      await tap(find.text('Open'));await tap(find.text(app.tr('Transfer options')));
      expect(tester.widget<SwitchListTile>(route).value,isFalse);expect(fast,findsOneWidget);
      await tap(find.widgetWithText(TextButton,app.tr('Close')));
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });

}
