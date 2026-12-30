// SPDX-License-Identifier: GPL-3.0-only
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('CPU cap is applied through Windows Settings and reported by the renderer',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int cpu=0,max=3,reads=0;
    String budget='Balanced';
    bool accept=false,malformed=false;
    final writes=<Object?>[];
    Map<String,int> status()=>{'limit':cpu,'maximum':max,'effective':
      math.min(budget=='Power saving'?2:max,cpu==0?max:math.min(cpu,max))};
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':reads++;return {'presets':'{}','hardware':'skipper','animationMode':'Off','renderBudget':budget,
          'desktopCpuBudget':malformed?{'limit':0,'effective':9,'maximum':3}:status()};
        case 'projects':case 'list':return [];
        case 'saveDesktopCpuBudget':
          writes.add(call.arguments);
          if(!accept)return null;
          cpu=call.arguments as int;return status();
        case 'setRenderBudget':budget=call.arguments as String;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> openSettings()async{
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.comma);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);await tester.pumpAndSettle();
      final category=find.byKey(const ValueKey('settings-category-editor'));
      await tester.ensureVisible(category);await tester.pump();
      await tester.tap(category);await tester.pumpAndSettle();
    }
    Finder choice(int n)=>find.byKey(ValueKey('desktop-cpu-limit-$n'));
    Future<void> show(Finder target)async{
      final list=find.byKey(const PageStorageKey('settings-editor'));
      final scrollable=find.descendant(of:list,matching:find.byType(Scrollable)).first;
      if(target.evaluate().isEmpty){
        // Settings uses a lazy list. Reset this specific viewport, not an
        // underlying Home/other Scrollable, before looking in either direction.
        tester.state<ScrollableState>(scrollable).position.jumpTo(0);
        await tester.pumpAndSettle();
        if(target.evaluate().isEmpty)
          await tester.scrollUntilVisible(target,200,scrollable:scrollable);
      }
      await tester.ensureVisible(target);await tester.pumpAndSettle();
    }
    Future<void> select(int n)async{
      await show(choice(n));await tester.tap(choice(n));await tester.pumpAndSettle();
    }
    final effective=find.byKey(const ValueKey('desktop-cpu-effective'));
    String cap()=>((tester.widget<ListTile>(effective).subtitle) as Text).data!;
    app.main();await tester.pumpAndSettle();
    final priorReads=reads;
    await openSettings();await show(choice(1));
    expect(reads,priorReads+1);expect(tester.widget<RadioListTile<int>>(choice(1)).groupValue,0);
    expect(cap(),'3 render threads');
    await select(1);
    expect(tester.widget<RadioListTile<int>>(choice(1)).groupValue,0);
    expect(cpu,0);expect(cap(),'3 render threads');
    accept=true;
    await select(1);
    expect(tester.widget<RadioListTile<int>>(choice(1)).groupValue,1);
    expect(cap(),'1 render thread');
    await select(4);expect(cap(),'3 render threads');
    expect(tester.widget<RadioListTile<int>>(choice(4)).groupValue,4);
    expect(find.text('Limited by this computer'),findsOneWidget);
    final power=find.byWidgetPredicate((w)=>w is RadioListTile<String>&&w.value=='Power saving');
    await show(power);await tester.tap(power);await tester.pumpAndSettle();
    await show(choice(4));expect(cap(),'2 render threads');
    expect(tester.widget<RadioListTile<int>>(choice(4)).groupValue,4);
    await select(0);expect(cap(),'2 render threads');expect(cpu,0);
    expect(writes,[1,1,4,0]);
    // Leave and reopen the actual route: authoritative persisted readback.
    await select(3);
    await tester.pageBack();await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    await openSettings();await show(choice(3));
    expect(tester.widget<RadioListTile<int>>(choice(3)).groupValue,3);
    expect(cap(),'2 render threads');
    await tester.pageBack();await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    max=6;cpu=0;budget='Balanced';
    await openSettings();await show(choice(1));
    expect(cap(),'6 render threads');
    expect(tester.widget<RadioListTile<int>>(choice(1)).groupValue,0);
    await tester.pageBack();await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    malformed=true;await openSettings();
    final unavailable=find.text('CPU control unavailable');
    await show(unavailable);expect(unavailable,findsOneWidget);
    expect(choice(1),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('Android settings never query or expose desktop CPU control',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int calls=0;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Dark','animationMode':'Off'};
      if(call.method.toLowerCase().contains('cpu'))calls++;
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:const app.Workspace(null,null,initialCategory:'editor')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const ValueKey('animation-mode-Off')),220,scrollable:find.byType(Scrollable).first);
    expect(find.byKey(const ValueKey('desktop-cpu-limit-1')),findsNothing);
    expect(calls,0);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
