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
    for(final value in [16,32,64,128])expect(app.desktopCacheBudget(value),value);
  });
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
