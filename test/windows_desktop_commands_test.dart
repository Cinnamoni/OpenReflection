// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('desktop commands search and filtered inclusive range',(){
    const command=app.DesktopCommand('a','Image','Reset inspection zoom');
    expect(command.matches('IMAGE zoom'),true);
    expect(command.matches('export'),false);
    expect(app.desktopSelectionRange(['a','b','c','d'],'d','b'),['b','c','d']);
    expect(app.desktopSelectionRange(['a','b','c'],'hidden','c'),['c']);
    expect(app.desktopSelectionRange(['a','b'],'a','missing'),isEmpty);
  });
  testWidgets('desktop keyboard, inspection wheel and command palette preserve edit recipe',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    var picks=0,renders=0;
    Map? last;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'pick':picks++;return true;
        case 'saveProject':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':return png;
        case 'draft':return {'texture':300};
        case 'render':renders++;last=Map.of(call.arguments as Map);
          return {'texture':1200,'thumb':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> ctrl(LogicalKeyboardKey key)async{
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }
    app.main();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('windows-command-menu')),findsOneWidget);
    await ctrl(LogicalKeyboardKey.keyO);
    expect(picks,1);
    expect(renders,greaterThan(0));
    await tester.tap(find.byKey(const ValueKey('windows-section-Looks')));
    await tester.pumpAndSettle();
    final before=Map.of(last!),count=renders;
    final center=tester.getCenter(find.byKey(const ValueKey('auto-preview-pane')));
    await tester.sendEventToBinding(PointerScrollEvent(position:center,scrollDelta:const Offset(0,-500),
      kind:PointerDeviceKind.mouse));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Reset inspection zoom'),findsOneWidget);
    final middle=await tester.startGesture(center,kind:PointerDeviceKind.mouse,buttons:kMiddleMouseButton);
    await middle.moveBy(const Offset(24,15));await middle.up();await tester.pumpAndSettle();
    await ctrl(LogicalKeyboardKey.keyK);
    expect(find.byType(AlertDialog),findsOneWidget);
    await tester.enterText(find.byType(TextField),'reset inspection zoom');
    await tester.pumpAndSettle();
    // Text entry owns its keys; Ctrl+O must not open a second picker.
    await ctrl(LogicalKeyboardKey.keyO);expect(picks,1);
    await tester.tap(find.widgetWithText(ListTile,'Reset inspection zoom'));await tester.pumpAndSettle();
    expect(find.byTooltip('Reset inspection zoom'),findsNothing);
    expect(last,before);expect(renders,count);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
