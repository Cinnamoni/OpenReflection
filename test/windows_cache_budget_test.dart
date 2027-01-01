// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('Windows cache limit rejects malformed and unsupported values',(){
    for(final value in [null,'64',32.0,-1,0,129])expect(app.desktopCacheBudget(value),32);
    for(final value in [16,32,64,128,256,512,1024,2048,4096])expect(app.desktopCacheBudget(value),value);
  });
  for(final language in ['en','ar'])testWidgets('Windows Settings separates compact disk and RAM cache selectors ($language)',(tester)async{
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1100,840);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final cache=PaintingBinding.instance.imageCache;
    final original=cache.maximumSizeBytes;
    final calls=<String>[];
    final clearReply=Completer<bool>();
    final progress=DesktopWorker.instance.cacheProgress;
    addTearDown(()=>progress.value=null);
    addTearDown(()=>cache.maximumSizeBytes=original);
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Dark',
        'animationMode':'Off','desktopDiskGiB':32};
      if(['saveDesktopDiskGiB','clearDesktopDiskCache','saveDesktopCacheMiB'].contains(call.method)){
        calls.add('${call.method}/${call.arguments}');
        if(call.method=='clearDesktopDiskCache')return clearReply.future;
        return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null,initialCategory:'editor')));
    await tester.pumpAndSettle();
    final detail=find.byKey(const PageStorageKey('settings-editor'));
    Future<Finder> visible(String key)async{
      final control=find.byKey(ValueKey(key));
      if(control.evaluate().isEmpty)await tester.scrollUntilVisible(control,220,
        scrollable:find.descendant(of:detail,matching:find.byType(Scrollable)).first);
      await tester.ensureVisible(control);await tester.pumpAndSettle();
      expect(control.hitTestable(),findsOneWidget);
      return control;
    }
    Future<void> select(String key)async{
      await tester.tap(await visible(key));await tester.pumpAndSettle();
    }
    final disk=await visible('windows-disk-cache-budget');
    final diskWidth=tester.getSize(disk).width;
    final ram=await visible('windows-memory-cache-budget');
    expect(tester.getSize(ram).width,closeTo(diskWidth,.01));
    expect(tester.widget<DropdownButton<int>>(ram).items!.map((e)=>e.value),app.desktopCacheBudgets);
    tester.view.physicalSize=const Size(520,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    await visible('windows-disk-cache-budget');
    expect(tester.getSize(disk).width,greaterThan(diskWidth));
    await select('windows-disk-cache-budget');
    await tester.tap(find.text('128 GiB').hitTestable().last);await tester.pumpAndSettle();
    expect(tester.widget<DropdownButton<int>>(find.byKey(const ValueKey('windows-disk-cache-budget'))).value,128);
    final clear=await visible('windows-disk-cache-clear');
    final percent=find.byKey(const ValueKey('windows-disk-cache-percent'));
    final indicator=find.byKey(const ValueKey('windows-disk-cache-progress-icon'));
    expect(percent,findsNothing);
    await tester.tap(clear);await tester.pump();
    // The global busy indicator is already present. The local progress
    // announcement must not move the clear action or the following controls.
    final waitingRect=tester.getRect(clear);
    progress.value=.42;await tester.pump();
    expect(tester.widget<Text>(percent).data,'42%');
    final meter=tester.widget<CircularProgressIndicator>(indicator);
    expect(meter.value,.42);expect(meter.semanticsLabel,app.tr('Disk cache'));
    expect(meter.semanticsValue,'42%');
    expect(tester.getRect(clear),waitingRect);
    expect(tester.widget<ListTile>(clear).enabled,isFalse);
    progress.value=.85;await tester.pump();
    expect(tester.widget<Text>(percent).data,'85%');expect(tester.getRect(clear),waitingRect);
    progress.value=null;clearReply.complete(true);await tester.pumpAndSettle();
    expect(percent,findsNothing);expect(indicator,findsNothing);
    expect(cache.maximumSizeBytes,original);
    await select('windows-memory-cache-budget');
    final largest=find.text('4096 MiB');
    if(largest.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(largest.last,150,
      scrollable:find.byType(Scrollable).last);
    await tester.ensureVisible(largest.hitTestable().last);await tester.tap(largest.hitTestable().last);await tester.pumpAndSettle();
    expect(cache.maximumSizeBytes,4096*1048576);
    expect(calls,['saveDesktopDiskGiB/128','clearDesktopDiskCache/null','saveDesktopCacheMiB/4096']);
    expect(tester.takeException(),isNull);
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  for(final desktop in [true,false])testWidgets('Decoded image cache budget is Windows local ($desktop)',(tester)async{
    debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final cache=PaintingBinding.instance.imageCache;
    final original=cache.maximumSizeBytes;
    addTearDown(()=>cache.maximumSizeBytes=original);
    cache.maximumSizeBytes=32*1048576;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var accepted=false;
    final writes=<Object?>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Dark','animationMode':'Off'};
      if(call.method=='saveDesktopCacheMiB'){writes.add(call.arguments);return accepted;}
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:const app.Workspace(null,null,initialCategory:'editor')));
    await tester.pumpAndSettle();
    final choice=find.byKey(const ValueKey('windows-memory-cache-budget'));
    if(desktop){
      final detail=find.byKey(const PageStorageKey('settings-editor'));
      if(choice.evaluate().isEmpty)await tester.scrollUntilVisible(choice,220,
        scrollable:find.descendant(of:detail,matching:find.byType(Scrollable)).first);
      await tester.ensureVisible(choice);await tester.pumpAndSettle();
      Future<void> select64()async{
        await tester.tap(choice);await tester.pumpAndSettle();
        await tester.tap(find.text('64 MiB').hitTestable().last);await tester.pumpAndSettle();
      }
      await select64();
      expect(cache.maximumSizeBytes,32*1048576,reason:'A failed save must retain the previous limit');
      expect(tester.widget<DropdownButton<int>>(choice).value,32);
      accepted=true;
      await select64();
      expect(cache.maximumSizeBytes,64*1048576);
      expect(tester.widget<DropdownButton<int>>(choice).value,64);
      expect(writes,[64,64]);
    }else{
      await tester.scrollUntilVisible(find.byKey(const ValueKey('animation-mode-Off')),220,scrollable:find.byType(Scrollable).first);
      expect(choice,findsNothing);
      expect(cache.maximumSizeBytes,32*1048576);
      expect(writes,isEmpty);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
