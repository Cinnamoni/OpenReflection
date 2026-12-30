// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  for(final windows in [false,true]){
    testWidgets('Paired Library sync starts, reports result and closes on ${windows?"Windows":"Android"}',(tester)async{
      debugDefaultTargetPlatformOverride=windows?TargetPlatform.windows:TargetPlatform.android;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls=<String>[];
      Object? args;
      String phase='idle';
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        switch(call.method){
          case 'tapPaired':return true;
          case 'tapAddresses':return '192.168.0.10';
          case 'librarySyncStart':args=call.arguments;phase=windows?'waiting':'connecting';return true;
          case 'librarySyncStatus':return {'phase':phase,'imported':phase=='success'?2:0,'sent':1,'skipped':0,'conflicts':phase=='success'?1:0};
          case 'librarySyncHistory':return jsonEncode(phase=='success'?[
            {'outcome':'success','date':1700000000000},
            {'outcome':'conflict','lineage':'project/1234567890123456','local':'project/2345678901234567','date':1700000000000}
          ]:[]);
          case 'librarySyncStop':return true;
          default:return null;
        }
      });
      String? review;
      try{
        await tester.binding.setSurfaceSize(windows?const Size(800,640):const Size(360,640));
        await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
          home:Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()async{
            review=await app.showLibrarySync(context,conserveMotion:true);
          },child:const Text('Open'))))));
        await tester.tap(find.text('Open'));await tester.pumpAndSettle();
        expect(find.text('Paired device'),findsOneWidget);
        await tester.tap(find.text('Sync now'));await tester.pump();await tester.pump(const Duration(milliseconds:50));
        expect(args,windows?'192.168.0.10':null);
        expect(find.text(windows?'Waiting for Android':'Connecting'),findsOneWidget);
        expect(find.byType(LinearProgressIndicator),findsOneWidget);
        expect(calls, isNot(contains('tapStart')));
        phase='success';
        await tester.pump(const Duration(milliseconds:750));await tester.pumpAndSettle();
        expect(find.text('Sync complete'),findsWidgets);
        expect(find.text('2 imported · 1 sent · 0 skipped · 1 conflicts'),findsOneWidget);
        expect(find.textContaining('Last successful sync'),findsOneWidget);
        final copy=find.byTooltip('Review copy');
        await tester.ensureVisible(copy);await tester.tap(copy);await tester.pumpAndSettle();
        expect(review,'project/2345678901234567');
        expect(calls.last,'librarySyncDismiss');
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());
        messenger.setMockMethodCallHandler(app.bridge,null);
        debugDefaultTargetPlatformOverride=null;
        await tester.binding.setSurfaceSize(null);
      }
    });
  }
  testWidgets('Unpaired Library disables synchronization',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async=>switch(call.method){
      'tapPaired'=>false,'librarySyncStatus'=>{'phase':'idle'},'librarySyncHistory'=>'[]',_=>true
    });
    try{
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:Builder(builder:(context)=>TextButton(
        onPressed:()=>app.showLibrarySync(context,conserveMotion:true),child:const Text('Open'))))));
      await tester.tap(find.text('Open'));await tester.pumpAndSettle();
      expect(find.text('Not paired'),findsOneWidget);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Sync now')).onPressed,isNull);
      await tester.tap(find.text('Close'));await tester.pumpAndSettle();
    }finally{
      await tester.pumpWidget(const SizedBox.shrink());
      messenger.setMockMethodCallHandler(app.bridge,null);
    }
  });
}
