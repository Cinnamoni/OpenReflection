// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('Windows cache limit rejects malformed and unsupported values',(){
    for(final value in [null,'64',32.0,-1,0,129])expect(app.desktopCacheBudget(value),32);
    for(final value in [16,32,64,128,256,512,1024,2048,4096])expect(app.desktopCacheBudget(value),value);
  });
  testWidgets('Windows Settings separates disk storage, clearing and 4 GiB decoded RAM',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final cache=PaintingBinding.instance.imageCache;
    final original=cache.maximumSizeBytes;
    final calls=<String>[];
    addTearDown(()=>cache.maximumSizeBytes=original);
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Dark',
        'animationMode':'Off','desktopDiskGiB':32};
      if(['saveDesktopDiskGiB','clearDesktopDiskCache','saveDesktopCacheMiB'].contains(call.method)){
        calls.add('${call.method}/${call.arguments}');return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:const app.Workspace(null,null,initialCategory:'editor')));
    await tester.pumpAndSettle();
    Future<void> select(String key)async{
      final control=find.byKey(ValueKey(key));
      if(control.evaluate().isEmpty)await tester.scrollUntilVisible(control,220,scrollable:find.byType(Scrollable).first);
      await tester.ensureVisible(control);await tester.pumpAndSettle();
      await tester.tap(control);await tester.pumpAndSettle();
    }
    await select('windows-disk-cache-budget');
    await tester.tap(find.text('128 GiB').last);await tester.pumpAndSettle();
    expect(tester.widget<DropdownButton<int>>(find.byKey(const ValueKey('windows-disk-cache-budget'))).value,128);
    await select('windows-disk-cache-clear');
    expect(cache.maximumSizeBytes,original);
    await select('desktop-cache-budget-4096');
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
    final choice=find.byKey(const ValueKey('desktop-cache-budget-64'));
    if(desktop){
      await tester.scrollUntilVisible(choice,220,scrollable:find.byType(Scrollable).first);
      await tester.ensureVisible(choice);await tester.pumpAndSettle();
      await tester.tap(choice);await tester.pumpAndSettle();
      expect(cache.maximumSizeBytes,32*1048576,reason:'A failed save must retain the previous limit');
      accepted=true;
      await tester.tap(choice);await tester.pumpAndSettle();
      expect(cache.maximumSizeBytes,64*1048576);
      expect(tester.widget<RadioListTile<int>>(choice).groupValue,64);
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
