// SPDX-License-Identifier: GPL-3.0-only
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,power,bytes) in [(false,false,false),(true,false,false),(false,true,false),(false,false,true)])testWidgets('Full-screen editor previews preserve the inspected region through rotation (reduced=$reduced,power=$power,bytes=$bytes)',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    int renders=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':bytes?'Light':'Dark',if(power)'renderBudget':'Power saving'};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'draft':return bytes?{'bytes':png}:{'texture':22};
        case 'render':renders++;last=Map.of(call.arguments as Map);return {if(bytes)'bytes':png else 'texture':33,'thumb':png};
        case 'saveProject':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    final before=Map.of(last),count=renders;
    await tester.tap(find.byTooltip('Full screen'));await tester.pumpAndSettle();
    final viewer=find.byType(InteractiveViewer);
    final artwork=find.descendant(of:viewer,matching:find.byType(bytes?Image:Texture));
    expect(artwork,findsOneWidget);
    if(bytes){await tester.runAsync(()=>precacheImage(tester.widget<Image>(artwork).image,tester.element(artwork)));await tester.pumpAndSettle();}
    Rect area()=>tester.getRect(viewer);
    Rect pixels()=>tester.getRect(artwork);
    double zoom()=>pixels().width/math.min(area().width,area().height*.75);
    Offset region(){
      final bounds=pixels(),centre=area().center;
      return Offset((centre.dx-bounds.left)/bounds.width,(centre.dy-bounds.top)/bounds.height);
    }
    final centre=area().center;
    final left=await tester.startGesture(centre-const Offset(40,0),pointer:5);
    final right=await tester.startGesture(centre+const Offset(40,0),pointer:6);
    await left.moveBy(const Offset(-50,0));await right.moveBy(const Offset(50,0));await tester.pump();
    await left.moveBy(const Offset(-55,0));await right.moveBy(const Offset(55,0));await tester.pump();
    await left.up();await right.up();await tester.pumpAndSettle();
    final factor=zoom();
    expect(factor,greaterThan(2));
    await tester.dragFrom(centre,const Offset(50,65));await tester.pumpAndSettle();
    final inspected=region();
    expect(inspected.dx,inInclusiveRange(.0,1.0));
    expect(inspected.dy,inInclusiveRange(.0,1.0));
    tester.view.physicalSize=const Size(640,360);
    await tester.pumpAndSettle();
    expect(zoom(),closeTo(factor,.001));
    expect(region().dx,closeTo(inspected.dx,.001),reason:'Horizontal source position must survive rotation');
    expect(region().dy,closeTo(inspected.dy,.001),reason:'Vertical source position must survive rotation');
    tester.view.physicalSize=const Size(360,740);
    await tester.pumpAndSettle();
    expect(region().dx,closeTo(inspected.dx,.001));
    expect(region().dy,closeTo(inspected.dy,.001));
    if(find.byTooltip('Reset zoom').hitTestable().evaluate().isEmpty){
      await tester.tap(viewer);await tester.pumpAndSettle();
    }
    final artElement=tester.element(artwork);
    await tester.flingFrom(area().center,const Offset(70,55),1200);await tester.pump(const Duration(milliseconds:16));
    final beforeReset=zoom();
    await tester.tap(find.byTooltip('Reset zoom'));await tester.pump();await tester.pump();
    await tester.pump(const Duration(milliseconds:50));
    final mid=zoom();
    print('FULLSCREEN RESET from=$beforeReset at50ms=$mid reduced=$reduced power=$power');
    if(reduced||power)expect(mid,closeTo(1,.001));
    else{
      expect(mid,inExclusiveRange(1,beforeReset),reason:'The normal reset eases the inspected artwork to fit');
      final finger=await tester.startGesture(area().center-const Offset(20,0));
      await finger.moveBy(const Offset(25,0));await tester.pump();
      final takeover=pixels();
      await tester.pump(const Duration(milliseconds:250));
      expect(pixels(),takeover,reason:'Touch immediately interrupts reset motion');
      await finger.up();await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Reset zoom'));await tester.pump();await tester.pump();
      await tester.pump(const Duration(milliseconds:50));
      expect(zoom(),greaterThan(1));
      // A resize during an explicit reset should complete the request in
      // the new viewport, not apply old translation on subsequent frames.
      tester.view.physicalSize=const Size(640,360);await tester.pumpAndSettle();
      expect(zoom(),closeTo(1,.001));
      tester.view.physicalSize=const Size(360,740);await tester.pumpAndSettle();
    }
    await tester.pumpAndSettle();
    expect(zoom(),closeTo(1,.001));
    expect(tester.element(artwork),same(artElement),reason:'Reset keeps the existing proof mounted');
    await tester.tap(find.byTooltip('Close'));await tester.pumpAndSettle();
    expect(viewer,findsNothing);
    expect(last,before);expect(renders,count);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
