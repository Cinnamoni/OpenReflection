// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  testWidgets('Update settings checks, downloads and installs only on explicit action',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    bool automatic=true;
    String phase='idle';
    bool available=false;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(app.updateBridge,(call)async{
      calls.add(call.method);
      if(call.method=='automatic')automatic=call.arguments as bool;
      if(call.method=='check')available=true;
      if(call.method=='download')phase='ready';
      return {'automatic':automatic,'installed':'2.09','phase':phase,'supported':true,
        if(available)...{'version':'2.10','size':10485760,'notes':'Test release','downloaded':phase=='ready'?10485760:0}};
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.updateBridge,null));
    await tester.pumpWidget(const MaterialApp(home:app.SoftwareUpdates()));
    await tester.pumpAndSettle();
    expect(find.text('2.09'),findsOneWidget);
    await tester.tap(find.byType(Switch));await tester.pumpAndSettle();
    expect(automatic,false);
    await tester.tap(find.text('Check for updates'));await tester.pumpAndSettle();
    expect(find.text('Test release'),findsOneWidget);
    expect(calls,contains('check'));
    expect(calls, isNot(contains('download')));
    await tester.tap(find.text('Download update'));await tester.pumpAndSettle();
    expect(find.text('Update verified and ready to install.'),findsOneWidget);
    expect(calls,isNot(contains('install')));
    await tester.tap(find.text('Install update'));await tester.pumpAndSettle();
    expect(calls.where((x)=>x=='install').length,1);
  });
}
