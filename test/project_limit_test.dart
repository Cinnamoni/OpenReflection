// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  testWidgets('Project retention is opt-in, validated and persisted without deleting on change',(tester)async{
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final previousLanguage=app.norwegian;
    app.norwegian=false;
    addTearDown(()=>app.norwegian=previousLanguage);
    final calls=<MethodCall>[];
    int? limit;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call);
      if(call.method=='settings')return {'presets':'{}','hardware':'skipper','projectLimit':limit};
      if(call.method=='setProjectLimit'){limit=call.arguments as int;return true;}
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> open()async{
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
        home:const app.Workspace(null,null,initialCategory:'library')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Auto-delete old projects'));
      await tester.pumpAndSettle();
    }
    final row=find.text('Auto-delete old projects');
    final input=find.byKey(const ValueKey('project-limit-input'));
    Iterable<MethodCall> writes()=>calls.where((c)=>c.method=='setProjectLimit');
    await open();
    expect(find.text('Disabled'),findsOneWidget);
    await tester.tap(row);await tester.pumpAndSettle();
    await tester.enterText(input,'0');
    await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    expect(find.text('Enter a number from 1 to 10000'),findsOneWidget);
    expect(writes(),isEmpty);
    await tester.enterText(input,'10001');
    await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    expect(find.text('Enter a number from 1 to 10000'),findsOneWidget);
    expect(writes(),isEmpty);
    await tester.enterText(input,'50');
    await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    expect(limit,50);
    expect(find.text('Keep 50 projects + favourites'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await open();
    expect(find.text('Keep 50 projects + favourites'),findsOneWidget);
    await tester.tap(row);await tester.pumpAndSettle();
    expect(find.text('50'),findsOneWidget);
    await tester.enterText(input,'25');
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(limit,50);
    expect(writes().length,1);
    await tester.tap(row);await tester.pumpAndSettle();
    await tester.tap(find.text('Turn off'));await tester.pumpAndSettle();
    expect(limit,0);
    expect(find.text('Disabled'),findsOneWidget);
    expect(writes().map((c)=>c.arguments).toList(),[50,0]);
    expect(calls.where((c)=>c.method=='removeProject'),isEmpty);
    expect(tester.takeException(),isNull);
  });
}
