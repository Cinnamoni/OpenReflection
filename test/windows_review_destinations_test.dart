// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Windows review offers independent NFC and PNG destinations',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      if(call.method=='tapAddresses')return '192.168.1.10';
      if(call.method=='tapPaired')return true;
      if(call.method=='settings')return {'fast':false};
      return false;
    });
    try{
      await tester.binding.setSurfaceSize(const Size(1280,800));
      await tester.pumpWidget(MaterialApp(home:app.Review(onePixelPng(),'Review photo',
        hardware:'skipper',extra:false)));
      await tester.pumpAndSettle();
      final send=find.byKey(const ValueKey('windows-send-skipper'));
      expect(send.hitTestable(),findsOneWidget);
      expect(find.text('Save to file').hitTestable(),findsOneWidget);
      expect(tester.getRect(send).overlaps(tester.getRect(find.text('Save to file'))),isFalse);
      expect(calls,isEmpty);
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(find.text('Wait for tap'),findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(calls,['tapPaired','tapAddresses','settings','tapStop']);
      await tester.tap(find.text('Save to file'));
      await tester.pumpAndSettle();
      expect(calls.last,'export');
      expect(send.hitTestable(),findsOneWidget);
    }finally{
      messenger.setMockMethodCallHandler(app.bridge,null);
      debugDefaultTargetPlatformOverride=null;
      await tester.binding.setSurfaceSize(null);
    }
  });
  for(final (size,scale,language) in [
    (const Size(1280,800),1.0,'en'),
    (const Size(900,640),2.0,'ar'),
    (const Size(560,760),1.5,'nb'),
  ])testWidgets('Windows Review uses a compact inspector at $size, $scale, $language',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=size;tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue=scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);return call.method=='export';
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,
        child:child!),
      home:app.Review(onePixelPng(),'Review photo',hardware:'skipper',extra:false,
        onFavorite:()async{},onSaveProfile:(_)async=>true,conserveMotion:true)));
    await tester.pumpAndSettle();
    final primary=find.byKey(const ValueKey('transfer-primary'));
    final artwork=find.byKey(const ValueKey('transfer-artwork'));
    final dock=find.byKey(const ValueKey('gallery-transfer-dock'));
    final send=find.byKey(const ValueKey('windows-send-skipper'));
    expect(primary.hitTestable(),findsOneWidget);
    expect(send,findsOneWidget);
    final style=tester.widget<FilledButton>(primary).style!;
    expect(style.minimumSize!.resolve({})!.height,44);
    expect(style.shape!.resolve({}),isA<RoundedRectangleBorder>());
    expect(tester.widget<AppBar>(find.byType(AppBar)).centerTitle,isFalse);
    final before=tester.getRect(artwork);
    if(size.width>=840){
      final appbar=tester.getRect(find.byType(AppBar));
      expect(tester.getRect(dock).top-appbar.bottom,inInclusiveRange(0,8),
        reason:'The desktop inspector starts with the proof region instead of floating in the middle.');
    }
    expect(calls,isEmpty);
    await tester.tap(primary);await tester.pumpAndSettle();
    expect(find.text(app.tr('Done')).hitTestable(),findsOneWidget);
    expect(calls,['export']);
    if(size.width>=840)expect(tester.getRect(artwork),before,
      reason:'Changing the destination panel must not move the approved artwork.');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    // Flutter verifies debug platform overrides before registered tearDowns.
    debugDefaultTargetPlatformOverride=null;
    app.selectAppLanguage('en');
  });
}
