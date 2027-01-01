// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  testWidgets('Android batch retry stays on the failed photo and locks cancellation during commit',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final result=Completer<int>();
    final decisions=<bool>[];
    Map? progress;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'batchZip':return result.future;
        case 'batchProgress':return progress;
        case 'batchDecision':decisions.add(call.arguments as bool);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:Text('Home'))));
    final pending=app.androidBatchExport(tester.element(find.text('Home')),const {});
    await tester.pump(const Duration(milliseconds:320));
    expect(find.byType(AlertDialog),findsNothing);
    progress={'total':3,'done':1,'failed':true,'writing':false};
    await tester.pump(const Duration(milliseconds:320));await tester.pumpAndSettle();
    expect(find.textContaining('2 / 3'),findsOneWidget);
    await tester.tap(find.text('Retry'));await tester.pump();
    expect(decisions,[true]);
    progress={'total':3,'done':3,'failed':false,'writing':true};
    await tester.pump(const Duration(milliseconds:320));await tester.pump();
    expect(find.text('Cancel'),findsNothing);
    result.complete(3);
    await tester.pump();await tester.pumpAndSettle();
    expect(await pending,3);
    expect(find.byType(AlertDialog),findsNothing);
    expect(find.text('Home'),findsOneWidget);
  });
}
