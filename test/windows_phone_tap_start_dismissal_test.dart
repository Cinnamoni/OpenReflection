// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(app.loadLanguagePacks);

  testWidgets('Closing Windows NFC while pairing cannot arm the remote after dismissal',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(980,680);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final pairReply=Completer<String>();
    final calls=<String>[];
    bool paired=false;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Light','animationMode':'Full'};
        case 'tapPaired':return paired;
        case 'tapAddresses':return '192.168.0.10';
        case 'tapPair':
          final secret=await pairReply.future;
          paired=true;
          return secret;
        case 'tapStart':case 'tapStartFast':case 'tapStop':return true;
        case 'tapStatus':return 'Waiting for phone tap';
      }
      return true;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    bool completed=false;
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
      home:Scaffold(body:Builder(builder:(ctx)=>TextButton(onPressed:()async{
        completed=false;await app.showPhoneTap(ctx);completed=true;
      },child:const Text('Open'))))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));await tester.pumpAndSettle();
    final dialog=find.byType(Dialog);
    final route=ModalRoute.of(tester.element(dialog))!;
    expect(route.transitionDuration,greaterThan(Duration.zero));
    final pair=find.text('Pair and wait for tap');
    await tester.ensureVisible(pair);await tester.pumpAndSettle();await tester.tap(pair);await tester.pump();
    expect(calls.where((c)=>c=='tapPair'),hasLength(1));
    final close=find.widgetWithText(TextButton,'Close');
    await tester.ensureVisible(close);await tester.tap(close);await tester.pump();
    expect(calls.where((c)=>c=='tapStop'),hasLength(1));
    expect(completed,isFalse,reason:'The closing route must still be mounted for this race.');
    expect(dialog,findsOneWidget);
    pairReply.complete('abcdefghijklmnopqrstuv');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(calls.where((c)=>c=='tapStart'||c=='tapStartFast'),isEmpty,
      reason:'A pairing reply from a closed dialog must not start a new transfer listener.');
    expect(calls.where((c)=>c=='tapStatus'),isEmpty);
    expect(completed,isTrue);
    expect(dialog,findsNothing);
    // The native pairing can have succeeded, but only a fresh explicit
    // arm in an open dialog may start its listener.
    await tester.tap(find.text('Open'));await tester.pumpAndSettle();
    final arm=find.text('Wait for tap');
    await tester.ensureVisible(arm);await tester.pumpAndSettle();await tester.tap(arm);await tester.pump();
    // The waiting artwork intentionally animates continuously in Full mode.
    await tester.pump(const Duration(milliseconds:250));
    expect(calls.where((c)=>c=='tapStart'),hasLength(1));
    expect(find.text('Waiting for phone tap'),findsOneWidget);
    final stop=find.text('Stop and close');
    await tester.ensureVisible(stop);await tester.tap(stop);await tester.pumpAndSettle();
    expect(calls.where((c)=>c=='tapStop'),hasLength(2));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
