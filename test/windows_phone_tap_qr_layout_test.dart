// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/tap_pairing.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows QR details reflow and retain exact private pairing ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);
    addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1024,820);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue=const FakeAccessibilityFeatures(disableAnimations:true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    const secret='0123456789abcdefghij_-',ip='192.168.0.10';
    final calls=<String>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      return switch(call.method){
        'tapPaired'=>true,'tapAddresses'=>ip,'tapShowCode'=>secret,
        'settings'=>{'fast':false},_=>true,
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
    await tap(find.text(app.tr('Transfer options')));
    await tap(find.text(app.tr('Show QR code')));
    final panel=find.byKey(const ValueKey('windows-tap-qr-panel'));
    final qr=find.descendant(of:panel,matching:find.byType(QrImageView));
    final addr=find.byKey(const ValueKey('windows-tap-qr-address'));
    final code=find.byKey(const ValueKey('windows-tap-qr-secret'));
    final manual=find.descendant(of:panel,matching:find.text(app.tr('Enter manually')));
    expect(tester.widget<QrImageView>(qr).data,tapPairingQr(ip,secret));
    expect(tester.widget<SelectableText>(addr).data,ip);
    expect(code,findsNothing);
    // Side-by-side at ordinary scale, respecting reading direction, with an
    // unchanged scan area and labelled, selectable network address.
    final q=tester.getRect(qr),a=tester.getRect(addr);
    expect(q.size,const Size(200,200));
    expect(a.top,lessThan(q.bottom));
    if(language=='en')expect(a.left,greaterThanOrEqualTo(q.right+8));
    else expect(a.right,lessThanOrEqualTo(q.left-8));
    await tap(manual);
    expect(tester.widget<SelectableText>(code).data,secret);
    expect(tester.takeException(),isNull);
    // High text scale and small windows use a vertical scan/detail layout.
    tester.view.physicalSize=const Size(390,340);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(tester.getRect(addr).top,greaterThan(tester.getRect(qr).bottom));
    expect(tester.widget<QrImageView>(qr).data,tapPairingQr(ip,secret));
    expect(tester.widget<SelectableText>(code).data,secret);
    expect(tester.takeException(),isNull);
    await tap(find.widgetWithText(TextButton,app.tr('Close')));
    expect(calls.where((m)=>m=='tapShowCode'),hasLength(1));
    expect(calls.where((m)=>['tapPair','tapStart','tapForget'].contains(m)),isEmpty);
    expect(calls.last,'tapStop');
    expect(find.byType(Dialog),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
