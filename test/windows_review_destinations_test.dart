// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  testWidgets('Windows review offers independent NFC and PNG destinations',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      if(call.method=='tapAddresses')return '192.168.1.10';
      if(call.method=='tapPaired')return true;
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
      expect(calls,isEmpty);
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(find.text('Wait for tap'),findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(calls,['tapPaired','tapAddresses','tapStop']);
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
}
