// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  const png=r'C:\Exports\Fjell 写真.PNG',other=r'C:\Exports\Second.png',zip=r'C:\Exports\Batch.zip';
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUp(()=>WindowsFileActions.lastExportPath=null);
  tearDown((){
    WindowsFileActions.lastExportPath=null;
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,null);
    messenger.setMockMethodCallHandler(app.bridge,null);
  });

  test('Native export drag can only target the exact latest successful absolute PNG',()async{
    final paths=<Object?>[];
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method=='dragExport')paths.add(call.arguments);
      return true;
    });
    expect(await WindowsFileActions.dragLastExport(png),false);
    WindowsFileActions.lastExportPath=zip;
    expect(await WindowsFileActions.dragLastExport(zip),false);
    WindowsFileActions.lastExportPath='relative.png';
    expect(await WindowsFileActions.dragLastExport('relative.png'),false);
    WindowsFileActions.lastExportPath=png;
    expect(await WindowsFileActions.dragLastExport(other),false);
    expect(await WindowsFileActions.dragLastExport(png),true);
    expect(paths,[png]);
  });

  testWidgets('Windows Home exposes the latest PNG drag handle only for deliberate primary mouse movement',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
      }
      return null;
    });
    final paths=<Object?>[];
    Completer<bool>? pending;
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method!='dragExport')return null;
      paths.add(call.arguments);
      return pending==null?false:await pending!.future;
    });
    final handle=find.byKey(const ValueKey('windows-drag-last-export'));
    app.main();await tester.pumpAndSettle();
    expect(handle,findsNothing);
    WindowsFileActions.lastExportPath=zip;await tester.pump();
    expect(handle,findsNothing);
    WindowsFileActions.lastExportPath=png;await tester.pump();
    expect(handle,findsOneWidget);
    Future<TestGesture> press({PointerDeviceKind kind=PointerDeviceKind.mouse,int buttons=kPrimaryMouseButton})=>
      tester.startGesture(tester.getCenter(handle),kind:kind,buttons:buttons);
    var gesture=await press();await gesture.moveBy(const Offset(3,0));await gesture.up();
    gesture=await press();await gesture.cancel();
    gesture=await press(buttons:kSecondaryMouseButton);await gesture.moveBy(const Offset(20,0));await gesture.up();
    gesture=await press(kind:PointerDeviceKind.touch);await gesture.moveBy(const Offset(20,0));await gesture.up();
    await tester.pumpAndSettle();expect(paths,isEmpty);
    // A changed export invalidates an already armed mouse gesture.
    gesture=await press();WindowsFileActions.lastExportPath=other;await tester.pump();
    await gesture.moveBy(const Offset(20,0));await gesture.up();await tester.pumpAndSettle();
    expect(paths,isEmpty);
    // A genuine drag copies only the current saved file through the native channel.
    pending=Completer<bool>();
    gesture=await press();await gesture.moveBy(const Offset(12,0));await tester.pump();
    expect(paths,[other]);
    await gesture.moveBy(const Offset(22,0));await gesture.up();await tester.pump();
    expect(paths,[other]);
    pending!.complete(false);pending=null;await tester.pumpAndSettle();
    // A cancelled native drop restores the control; a fresh drag can retry.
    gesture=await press();await gesture.moveBy(const Offset(18,0));await gesture.up();await tester.pumpAndSettle();
    expect(paths,[other,other]);
    expect(WindowsFileActions.lastExportPath,other);
    expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=TargetPlatform.android;
    app.main();await tester.pumpAndSettle();
    expect(handle,findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
