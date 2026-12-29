// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Windows settings search finds choice descriptions without changing preferences',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final calls=<String>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Dark',
        'animationMode':'Off','renderBudget':'Balanced'};
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    final search=find.byKey(const ValueKey('settings-search'));
    await tester.enterText(search,'smaller drafts');await tester.pumpAndSettle();
    final result=find.text('Power saving');
    expect(result,findsOneWidget);
    await tester.tap(result);await tester.pumpAndSettle();
    expect(find.text('Editor & rendering'),findsOneWidget);
    final choice=find.widgetWithText(RadioListTile<String>,'Power saving');
    expect(choice.hitTestable(),findsOneWidget);
    expect(tester.widget<RadioListTile<String>>(choice).groupValue,'Balanced');
    expect(calls, ['settings']);
    await tester.tap(find.byType(BackButton));await tester.pumpAndSettle();
    await tester.enterText(search,'bluetooth');await tester.pumpAndSettle();
    expect(find.text('Fast Bluetooth transfer'),findsNothing);
    expect(calls,['settings']);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
