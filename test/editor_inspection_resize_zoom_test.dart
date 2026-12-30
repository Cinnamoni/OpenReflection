// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final pinned in [false,true])testWidgets(
      'Editor inspection remains on the same source region after resizing (pinned=$pinned)',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Map last={};int renders=0;
    String? savedState;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'draft':return {'texture':22};
        case 'snapshot':return png;
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'saveProject':savedState=(call.arguments as Map)['state'];return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    if(pinned){await tester.tap(find.text('Pin A'));await tester.pumpAndSettle();}
    await tester.tap(find.text('Adjust'));await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
    final before=Map.of(last),count=renders,saved=jsonDecode(savedState!);
    final artwork=find.byWidgetPredicate((w)=>w is Texture&&w.textureId==33);
    final viewport=find.ancestor(of:artwork,matching:find.byWidgetPredicate(
      (w)=>w is GestureDetector&&w.onScaleStart!=null)).first;
    Rect area()=>tester.getRect(viewport);
    Rect pixels()=>tester.getRect(artwork);
    Offset region(){
      final bounds=pixels(),centre=area().center;
      return Offset((centre.dx-bounds.left)/bounds.width,(centre.dy-bounds.top)/bounds.height);
    }
    final portrait=area();
    if(!pinned){
      await tester.tapAt(portrait.center);
      await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
      expect(find.bySemanticsLabel("Show controls"),findsOneWidget);
      await tester.tapAt(tester.getCenter(find.byType(InteractiveViewer)));await tester.pumpAndSettle();
      await tester.tap(find.byTooltip("Close"));await tester.pumpAndSettle();
      expect(area(),portrait);expect(renders,count);
    }
    final point=portrait.topLeft+Offset(portrait.width*.20,portrait.height*.5);
    await tester.tapAt(point);await tester.pump(const Duration(milliseconds:40));
    await tester.tapAt(point);await tester.pumpAndSettle();
    expect(find.byTooltip('Reset inspection zoom'),findsOneWidget);
    final factor=pixels().width/area().width;
    expect(factor,greaterThan(2));
    await tester.dragFrom(point,Offset(portrait.width*.95,0));await tester.pumpAndSettle();
    final inspected=region();
    expect(inspected.dx,lessThan(.25));
    for(final width in [600.0,840.0,1024.0,1200.0]){
      tester.view.physicalSize=Size(width,900);
      await tester.pumpAndSettle();
      final controls=tester.getRect(find.byKey(const ValueKey('editor-controls-panel')));
      expect(controls.overlaps(area()),isFalse);
      expect(area().width,greaterThan(0));
      expect(region().dx,closeTo(inspected.dx,.001));
      expect(region().dy,closeTo(inspected.dy,.001));
      expect(renders,count);
    }
    tester.view.physicalSize=const Size(640,360);
    await tester.pumpAndSettle();
    expect(area().width,lessThan(portrait.width));
    expect(pixels().width/area().width,closeTo(factor,.001));
    expect(pixels().left,lessThanOrEqualTo(area().left+.01),reason:'The zoomed preview must not slip outside its clip');
    expect(pixels().right,greaterThanOrEqualTo(area().right-.01));
    expect(region().dx,closeTo(inspected.dx,.001));
    expect(region().dy,closeTo(inspected.dy,.001));
    if(pinned){
      // Both sides of the live comparison use the same viewport transform.
      final reference=find.byType(Image).last;
      expect(tester.getRect(reference),pixels());
    }
    tester.view.physicalSize=const Size(360,740);
    await tester.pumpAndSettle();
    expect(region().dx,closeTo(inspected.dx,.001));
    expect(region().dy,closeTo(inspected.dy,.001));
    // The magnifier uses the viewport-relative pan to sample the precise
    // source region, rather than treating that pan as logical pixels.
    await tester.tap(find.byTooltip('Loupe magnification'));await tester.pumpAndSettle();
    await tester.tap(find.text('4×'));await tester.pumpAndSettle();
    final finger=await tester.startGesture(area().center+Offset(area().width*.20,0));
    await tester.pump(const Duration(milliseconds:600));await tester.pump();
    expect(find.text('4×'),findsOneWidget);
    final lens=tester.widget<Positioned>(find.byWidgetPredicate((w)=>w is Positioned&&w.width==4800&&w.height==6400));
    final radius=math.min(148.0,area().shortestSide*.52)/2;
    expect((radius-lens.left!)/4,closeTo((inspected.dx+.20/factor)*1200,.6));
    expect((radius-lens.top!)/4,closeTo(inspected.dy*1600,.6));
    await finger.up();await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reset inspection zoom'));await tester.pumpAndSettle();
    expect(pixels(),area());
    expect(last,before);
    expect(renders,count,reason:'Inspection must not render or change the edit');
    expect(jsonDecode(savedState!),saved);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
