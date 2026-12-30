// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Control placement migrates the left preference and preserves haptics',(tester)async{
    tester.view.devicePixelRatio=1;
    tester.view.physicalSize=const Size(600,1500);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var hand='left';
    final writes=<Object?>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Dark',
        'androidLeft':hand=='left','androidRight':hand=='right','androidQuiet':true};
      if(call.method=='setting'){
        writes.add(call.arguments);
        hand=(call.arguments as Map)['value'] as String;
        return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:const app.Workspace(null,null,initialCategory:'appearance')));
    await tester.pumpAndSettle();
    Finder tile(String value)=>find.byKey(ValueKey('android-hand-$value'));
    expect(tester.widget<RadioListTile<String>>(tile('left')).groupValue,'left');
    for(final value in ['right','default']){
      await tester.tap(tile(value));await tester.pumpAndSettle();
      expect(tester.widget<RadioListTile<String>>(tile(value)).groupValue,value);
      expect(writes.last,{'key':'androidHand','value':value});
    }
    expect(writes,hasLength(2));
  });
  testWidgets('Expanded touch settings retain the active category when narrowed',(tester)async{
    tester.view.devicePixelRatio=1;
    tester.view.physicalSize=const Size(960,800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Dark'};
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    final panes=find.byKey(const ValueKey('android-settings-panes'));
    final search=find.byKey(const ValueKey('settings-search'));
    expect(panes,findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('settings-category-appearance')));
    await tester.pumpAndSettle();
    expect(search,findsOneWidget);
    expect(tester.getRect(search).right,lessThan(tester.getRect(find.text('Theme')).left));
    tester.view.physicalSize=const Size(360,740);
    await tester.pumpAndSettle();
    expect(panes,findsNothing);
    expect(search,findsNothing);
    expect(find.text('Theme'),findsOneWidget);
    expect(calls.where(['setting','render','draft','saveProject'].contains),isEmpty);
    expect(tester.takeException(),isNull);
  });
  for(final (reduced,rtl,power) in [(false,false,false),(true,false,false),(false,true,false),(false,false,true)]){
    testWidgets('Settings category arrival follows navigation direction (reduced=$reduced,rtl=$rtl,power=$power)',(tester)async{
      tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final prefs={'hardware':'skipper','presets':'{}','appearance':'Dark','fast':true,
        if(power)'renderBudget':'Power saving'};
      int settingsReads=0,writes=0;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        if(call.method=='settings'){settingsReads++;return prefs;}
        if(call.method=='setting'){writes++;return true;}
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:rtl?TextDirection.rtl:TextDirection.ltr,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      final search=find.byKey(const ValueKey('settings-search'));
      final appearance=find.byKey(const ValueKey('settings-category-appearance'));
      final theme=find.text('Theme');
      final indexRect=tester.getRect(search);
      final reads=settingsReads;
      await tester.tap(appearance);await tester.pump();
      expect(find.widgetWithText(AppBar,'Appearance'),findsOneWidget);
      expect(theme.hitTestable(),findsOneWidget);
      expect(search,findsNothing,reason:'Outgoing settings must not remain interactive.');
      final first=tester.getRect(theme);
      final arrival=find.byKey(const ValueKey('settings-category-arrival'));
      expect(tester.widget<Opacity>(arrival).opacity,closeTo(reduced||power?1:.82,.01));
      await tester.pump();await tester.pump(const Duration(milliseconds:55));
      final middle=tester.getRect(theme);
      await tester.pumpAndSettle();
      final settled=tester.getRect(theme);
      expect(tester.widget<Opacity>(arrival).opacity,1);
      if(reduced||power){
        expect(first,settled);expect(middle,settled);
      }else{
        final direction=rtl?-1:1;
        expect((first.left-settled.left)*direction,greaterThan(7));
        expect((middle.left-settled.left)*direction,inExclusiveRange(0,(first.left-settled.left)*direction));
        expect(first.top,settled.top);
      }
      // Back returns to the index in the opposite direction, without
      // leaving either old category controls or a blocked search field.
      await tester.tap(find.byType(BackButton));await tester.pump();
      expect(theme,findsNothing);expect(search.hitTestable(),findsOneWidget);
      final back=tester.getRect(search);
      if(reduced||power)expect(back,indexRect);
      else expect((indexRect.left-back.left)*(rtl?-1:1),greaterThan(7));
      await tester.pumpAndSettle();
      expect(tester.getRect(search),indexRect);
      // Re-enter and immediately interrupt an unfinished transition.
      await tester.tap(appearance);await tester.pump();
      await tester.tap(find.byType(BackButton));await tester.pumpAndSettle();
      expect(search.hitTestable(),findsOneWidget);expect(theme,findsNothing);
      expect(tester.getRect(search),indexRect);
      // A search target should be usable immediately and retain its
      // native setting without writing or reloading as part of animation.
      await tester.enterText(search,'BLE');await tester.pumpAndSettle();
      final hit=find.text('Fast Bluetooth transfer');
      await tester.ensureVisible(hit);await tester.pumpAndSettle();
      await tester.tap(hit);await tester.pump();
      expect(find.widgetWithText(AppBar,'Frame & transfer'),findsOneWidget);
      expect(search,findsNothing);
      await tester.pumpAndSettle();
      expect(hit.hitTestable(),findsOneWidget);
      expect(tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile,'Fast Bluetooth transfer')).value,isTrue);
      expect(settingsReads,reads);expect(writes,0);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
