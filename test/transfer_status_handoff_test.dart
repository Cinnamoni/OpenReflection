// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'motion_frames.dart';
import 'transfer_motion_test.dart' show state;

void main(){
  for(final reduced in [false,true])
  testWidgets('Transfer status remains visible at native phase handoffs (reduced=$reduced)',(tester)async{
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final replies=<Completer<Map<String,Object>>>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='send')return state('Tap the NFC corner of your frame',-1);
      if(call.method=='progress'){
        final reply=Completer<Map<String,Object>>();replies.add(reply);return reply.future;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(
      builder:(ctx,child)=>MediaQuery(data:MediaQuery.of(ctx).copyWith(disableAnimations:reduced),child:child!),
      home:app.Review(onePixelPng(),'Review photo',hardware:'skipper')));
    await tester.pumpAndSettle();
    final artwork=find.byKey(const ValueKey('transfer-artwork'));
    final artRect=tester.getRect(artwork);
    final status=find.byKey(const ValueKey('transfer-status'));
    double opacity()=>tester.widgetList<Opacity>(find.ancestor(of:status,matching:find.byType(Opacity)))
      .fold(1.0,(a,b)=>a*b.opacity);
    await tester.tap(find.byKey(const ValueKey('transfer-primary')));await tester.pump();
    await pumpMotion(tester,650);
    expect(replies,hasLength(1));
    expect(opacity(),closeTo(1,.01));
    final firstFrameOpacities=<double>[];
    Future<void> handoff(Map<String,Object> next,String label)async{
      replies.last.complete(next);
      await tester.pump(); // native reply changes immediately, no clock advance
      if(find.text(label).evaluate().isEmpty)await tester.pump();
      debugPrint('$label first-frame opacity=${opacity()} (reduced=$reduced)');
      expect(find.text(label),findsOneWidget);
      firstFrameOpacities.add(opacity());
      expect(tester.getRect(artwork),artRect);
    }
    await handoff(state('Sending photo',35),'Sending photo');
    expect(find.text('Done'),findsNothing);
    expect(tester.widget<app.OperationProgressBar>(find.byType(app.OperationProgressBar)).progress.value,lessThanOrEqualTo(.35));
    await pumpMotion(tester,650);
    expect(replies,hasLength(2));
    await handoff(state('Waiting for the frame',99),'Finishing transfer');
    expect(find.text('Done'),findsNothing);
    await pumpMotion(tester,650);
    expect(replies,hasLength(3));
    await handoff(state('Your frame is refreshing.',100,busy:false,accepted:true),'Photo sent');
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('transfer-primary'))).onPressed,isNotNull);
    expect(find.text('Done'),findsOneWidget);
    expect(firstFrameOpacities,everyElement(closeTo(1,.01)),
      reason:'The new confirmed status must not disappear at any phase handoff.');
    final check=find.descendant(of:status,matching:find.byWidgetPredicate((w)=>
      w is CustomPaint&&w.painter.runtimeType.toString()=='_Check'));
    double checkFraction(){
      final dynamic painter=tester.widget<CustomPaint>(check).painter!;
      return painter.fraction as double;
    }
    if(reduced){expect(checkFraction(),1);}
    else{
      expect(checkFraction(),lessThan(1));
      await pumpMotion(tester,80);
      expect(checkFraction(),greaterThan(0));expect(checkFraction(),lessThan(1));
    }
    await tester.pumpAndSettle();
    expect(checkFraction(),1);
    // Once acceptance has been shown, background/resume isn't a second
    // acceptance. The completion mark must never become undrawn again.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(checkFraction(),1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(checkFraction(),1,reason:'A completed check must not replay when the app returns');
    expect(find.text('Photo sent'),findsOneWidget);
    expect(find.text('Done'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('An immediate transfer failure is readable without waiting for the entrance fade',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='send')return state('Connection lost. Move closer and retry.',-1,busy:false);
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(home:app.Review(onePixelPng(),'Review photo',hardware:'skipper')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('transfer-primary')));
    await tester.pump();await tester.pump();
    final status=find.byKey(const ValueKey('transfer-status'));
    expect(find.text('Connection lost. Move closer and retry.'),findsOneWidget);
    final opacity=tester.widgetList<Opacity>(find.ancestor(of:status,matching:find.byType(Opacity)))
      .fold(1.0,(a,b)=>a*b.opacity);
    expect(opacity,closeTo(1,.01));
    final retry=find.byKey(const ValueKey('transfer-primary'));
    expect(tester.widget<FilledButton>(retry).onPressed,isNotNull);
    expect(find.text('Retry'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for(final reduced in [false,true])
  testWidgets('Idle transfer summary stays visible on app resume (reduced=$reduced)',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async=>null);
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(
      builder:(ctx,child)=>MediaQuery(data:MediaQuery.of(ctx).copyWith(disableAnimations:reduced),child:child!),
      home:app.Review(onePixelPng(),'Review photo',hardware:'skipper',
        summary:const Text('Image settings'))));
    final summary=find.text('Image settings');
    double opacity()=>tester.widgetList<Opacity>(find.ancestor(of:summary,matching:find.byType(Opacity)))
      .fold(1.0,(a,b)=>a*b.opacity);
    expect(opacity(),reduced?1:0);
    await pumpMotion(tester,48);
    expect(opacity(),reduced?1:inExclusiveRange(0,1));
    await tester.pumpAndSettle();
    expect(opacity(),1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(opacity(),1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(opacity(),1,reason:'The visible summary must not replay its entrance on resume');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
