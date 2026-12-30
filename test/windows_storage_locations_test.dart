// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  testWidgets('Windows storage location changes require explicit confirmation and schedule only',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final schedules=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'desktopStorageInfo':return {'workspace':'C:/current','cache':'C:/current/cache','portable':false,'status':''};
        case 'chooseFolder':return 'D:/new';
        case 'desktopScheduleStorage':schedules.add(Map.of(call.arguments as Map));return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(home:app.Workspace(null,null,initialCategory:'library')));
    await tester.pumpAndSettle();
    Future<void> choose()async{
      await tester.ensureVisible(find.text('Desktop storage locations'));await tester.pumpAndSettle();
      await tester.tap(find.text('Desktop storage locations'));await tester.pumpAndSettle();
      await tester.tap(find.text('Copy workspace to another folder'));await tester.pumpAndSettle();
    }
    await choose();expect(schedules,isEmpty);
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(schedules,isEmpty);
    await choose();
    await tester.tap(find.text('Apply on restart'));await tester.pumpAndSettle();
    expect(schedules,[{'mode':'workspace','parent':'D:/new'}]);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
