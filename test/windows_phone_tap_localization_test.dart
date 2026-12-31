// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (language,unpaired,paired,tapLabel,connect,send,accepted,stats,recovery) in [
    ('nb','Sammenkobling kreves · 192.168.0.10 · Standard Bluetooth',
      'Sammenkobling konfigurert · 192.168.0.10 · Standard Bluetooth','Berør','Koble til','Send til rammen','Godkjent',
      '2048 byte skrevet · 1.0 KiB/s · ca. 2 s igjen',
      'Kontroller Wi-Fi og Bluetooth. Hvis sendingen stopper opp, slå av Rask Bluetooth-overføring i Overføringsvalg.'),
    ('ar','يلزم الاقتران · 192.168.0.10 · Bluetooth قياسي',
      'تم إعداد الاقتران · 192.168.0.10 · Bluetooth قياسي','المس','اتصل','إرسال إلى الإطار','تم القبول',
      '2048 بايت مكتوبة · 1.0 KiB/s · نحو 2 ث متبقية',
      'تحقّق من Wi-Fi وBluetooth. إذا توقف الإرسال، أوقف نقل Bluetooth السريع في خيارات النقل.'),
  ])testWidgets('Windows NFC summary and stages are localized at large text ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(480,320);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    tester.platformDispatcher.accessibilityFeaturesTestValue=const FakeAccessibilityFeatures(disableAnimations:true);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    const secret='0123456789abcdefghij_-';
    final calls=<MethodCall>[];
    String status='Waiting for phone tap (90 seconds)';
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call);
      return switch(call.method){
        'tapPaired'=>false,'tapAddresses'=>'192.168.0.10','tapPair'=>secret,
        'tapStatus'=>status,_=>true,
      };
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:Scaffold(body:Builder(builder:(ctx)=>TextButton(onPressed:()=>app.showPhoneTap(ctx),child:const Text('Open'))))));
    Future<void> press(String label)async{
      final item=find.text(label);await tester.ensureVisible(item);await tester.pumpAndSettle();
      expect(item.hitTestable(),findsOneWidget);await tester.tap(item);await tester.pump();
    }
    await press('Open');await tester.pumpAndSettle();
    final summary=find.byKey(const ValueKey('windows-connection-summary'));
    expect(tester.widget<Text>(summary).data,unpaired);
    expect(find.byKey(const ValueKey('windows-connection-panel')),findsOneWidget);
    await press(app.tr('Pair and wait for tap'));await tester.pump(const Duration(milliseconds:250));
    expect(tester.widget<Text>(summary).data,paired);
    expect(calls.where((c)=>c.method=='tapStart').single.arguments,'192.168.0.10');
    for(final label in [tapLabel,connect,send,accepted])expect(find.text(label),findsOneWidget);
    Finder stage(String id)=>find.byKey(ValueKey('windows-tap-stage-$id'));
    expect(tester.widget<Semantics>(stage('waiting')).properties.selected,isTrue);
    expect(tester.widget<Semantics>(stage('sending')).properties.selected,isFalse);
    final waitingDecoration=find.descendant(of:stage('waiting'),matching:find.byType(DecoratedBox)).first;
    final sendingDecoration=find.descendant(of:stage('sending'),matching:find.byType(DecoratedBox)).first;
    expect((tester.widget<DecoratedBox>(waitingDecoration).decoration as BoxDecoration).color,
      isNot((tester.widget<DecoratedBox>(sendingDecoration).decoration as BoxDecoration).color));
    status='Sending photo · 54%\n2048 2000';
    await tester.pump(const Duration(milliseconds:500));await tester.pump();
    expect(find.text('54%'),findsOneWidget);expect(find.text(stats),findsOneWidget);
    expect(tester.widget<Semantics>(stage('waiting')).properties.selected,isFalse);
    expect(tester.widget<Semantics>(stage('sending')).properties.selected,isTrue);
    status='Transfer stopped. Check Bluetooth, frame access and range.';
    await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
    expect(find.text(recovery),findsOneWidget);expect(find.text(stats),findsNothing);
    expect(find.text(app.tr('Transfer options')),findsOneWidget);
    expect(tester.takeException(),isNull);
    status='Waiting for phone tap';
    await press(app.tr('Try again'));await tester.pump(const Duration(milliseconds:250));
    status='Frame accepted the photo. Check the display.';
    await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
    expect(find.text(app.tr('Photo accepted')),findsOneWidget);
    expect(tester.widget<Semantics>(stage('accepted')).properties.selected,isTrue);
    expect(find.text(app.tr('Send again')),findsOneWidget);
    await press(app.tr('Done'));await tester.pumpAndSettle();
    expect(calls.last.method,'tapStop');expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
