// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/tap_pairing.dart';

void main(){
  for(final windows in [false,true]){
    testWidgets('NFC remote pairing and completion on ${windows?"Windows":"Android"}',(tester)async{
      debugDefaultTargetPlatformOverride=windows?TargetPlatform.windows:TargetPlatform.android;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls=<String>[];
      const key='0123456789abcdefghij_-';
      var status=windows?'Waiting for phone tap (90 seconds)':'Tap Skipper now';
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        return switch(call.method){
          'tapPaired'=>false,
          'tapAddresses'=>'192.168.0.10',
          'tapPair'=>key,
          'tapScan'=>tapPairingQr('192.168.0.10',key),
          'tapStatus'=>status,
          _=>true,
        };
      });
      try{
        await tester.binding.setSurfaceSize(windows?const Size(860,640):const Size(360,640));
        await tester.pumpWidget(MaterialApp(theme:app.studioTheme(windows?Brightness.light:Brightness.dark),
          home:Scaffold(body:Builder(builder:(context)=>TextButton(
            onPressed:()=>app.showPhoneTap(context),child:const Text('Open'))))));
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(find.textContaining('experimental'),findsNothing);
        await tester.tap(find.text(windows?'Pair and wait for tap':'Scan QR code'));
        await tester.pump();
        if(!windows){
          await tester.pumpAndSettle();
          expect(find.text('Check your PC'),findsOneWidget);
          await tester.tap(find.text('Start NFC'));
        }
        await tester.pump();
        await tester.pump(const Duration(milliseconds:250));
        expect(calls,contains(windows?'tapStartFast':'tapStart'));
        expect(find.text(windows?'Scan with Android':'Tap Skipper'),findsOneWidget);
        if(windows){
          status='Sending photo · 54%\n2048 2000';
          await tester.pump(const Duration(milliseconds:500));
          await tester.pump();
          expect(find.text('54%'),findsOneWidget);
          expect(find.textContaining('2048 bytes written · 1.0 KiB/s · ~2 s left'),findsOneWidget);
          expect(find.text('Send again'),findsNothing);
          status='Transfer stopped. Check Bluetooth, frame access and range.';
          await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
          expect(find.text('Transfer interrupted'),findsOneWidget);
          expect(find.textContaining('bytes written'),findsNothing);
          status='Waiting for phone tap';
          await tester.tap(find.text('Try again'));await tester.pump();
          expect(calls.where((name)=>name=='tapStartFast'),hasLength(2));
        }
        status=windows?'Frame accepted the photo. Check the display.':'Tap sent. Check Windows for progress.';
        await tester.pump(const Duration(milliseconds:500));
        await tester.pumpAndSettle();
        expect(find.text(windows?'Photo accepted':'Tap sent to Windows'),findsOneWidget);
        expect(find.text('Send again'),windows?findsOneWidget:findsNothing);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(calls.last,'tapStop');
      }finally{
        messenger.setMockMethodCallHandler(app.bridge,null);
        debugDefaultTargetPlatformOverride=null;
        await tester.binding.setSurfaceSize(null);
      }
    });
  }
}
