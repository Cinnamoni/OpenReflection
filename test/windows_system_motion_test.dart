// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Native Windows reduced motion overrides Full and recovers live',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Dark','animationMode':'Full'};
        case 'projects':case 'list':return [];
      }
      return null;
    });
    Future<bool?> Function() answer=()async=>false;
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method=='systemAnimationsEnabled')return answer();
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    Future<void> notify()async{
      await messenger.handlePlatformMessage(WindowsFileActions.picker.name,
        const StandardMethodCodec().encodeMethodCall(const MethodCall('systemAnimationsChanged')),(_){});
      await tester.pump();
    }
    app.main();await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.comma);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    final appearance=find.byKey(const ValueKey('settings-category-appearance'));
    final arrival=find.byKey(const ValueKey('settings-category-arrival'));
    Future<void> category(bool motion)async{
      await tester.tap(appearance);await tester.pump();
      expect(tester.widget<Opacity>(arrival).opacity,closeTo(motion ? .82 : 1,.01));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));await tester.pumpAndSettle();
    }
    await category(false);
    final stale=Completer<bool?>();
    answer=()=>stale.future;await notify();
    answer=()async=>true;await notify();await tester.pumpAndSettle();
    stale.complete(false);await tester.pumpAndSettle();
    await category(true);
    answer=()async=>false;await notify();await tester.pumpAndSettle();
    await category(false);
    answer=()async=>null;await notify();await tester.pumpAndSettle();
    await category(true);
    expect(calls.where((s)=>['render','draft','saveProject','setAnimationMode'].contains(s)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
