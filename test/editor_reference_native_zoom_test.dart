// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final colour in [false,true])testWidgets(
      '${colour?'Colour comparison':'A/B'} double-tap never shrinks a high-density proof below its viewport',(tester)async{
    tester.view.physicalSize=const Size(1440,2960);
    tester.view.devicePixelRatio=4;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    int snapshots=0;
    final proofs=<Map>[];
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper','Cel Colour'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':colour};
        case 'inkProof':proofs.add(Map.of(call.arguments as Map));return {'texture':call.arguments['proofSlot']=='a'?91:92};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'draft':return {'texture':22};
        case 'render':last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'snapshot':
          snapshots++;
          return png;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);await tester.pumpAndSettle();
      await tester.tap(finder.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    if(colour){
      await tap(find.text(app.tr('Color')));
      await tap(find.byTooltip('Compare colours'));
      expect(proofs.length,2);
    }else{
      await tap(find.text('Pin A'));
      expect(find.text('Clear A'),findsOneWidget);
      expect(snapshots,1);
      await tap(find.text('Fill'));
      expect(last['fill'],1);
      await tap(find.text('A/B'));
    }
    expect(find.widgetWithText(AppBar,'Compare'),findsOneWidget);
    final artwork=colour?find.byType(Texture).first:find.byType(Image).first;
    final viewport=find.ancestor(of:artwork,matching:find.byWidgetPredicate(
      (w)=>w is GestureDetector&&w.onScaleStart!=null)).first;
    Rect area()=>tester.getRect(viewport);
    Rect pixels()=>tester.getRect(artwork);
    Offset region(){
      final bounds=pixels(),centre=area().center;
      return Offset((centre.dx-bounds.left)/bounds.width,(centre.dy-bounds.top)/bounds.height);
    }
    final portrait=area();
    expect(portrait.width*4,greaterThan(1200),reason:'The visible proof is larger than its native pixel width');
    final before=Map.of(last);
    final point=portrait.topLeft+Offset(portrait.width*.20,portrait.height*.3);
    await tester.tapAt(point);await tester.pump(const Duration(milliseconds:40));
    await tester.tapAt(point);await tester.pumpAndSettle();
    expect(pixels(),area(),reason:'Double-tap must not shrink the artwork below its fitted viewport');
    expect(region(),const Offset(.5,.5));
    // The newly added vertical split must preserve the same coverage.
    await tap(find.byKey(const ValueKey('compare-axis')));
    expect(find.byIcon(Icons.swap_vert),findsOneWidget);
    expect(pixels(),area());
    // Actual pinch can still magnify, then double-tap returns to fit.
    final p1=portrait.topLeft+Offset(portrait.width*.2,portrait.height*.2);
    final p2=portrait.topLeft+Offset(portrait.width*.3,portrait.height*.3);
    final f1=await tester.startGesture(p1,pointer:5);
    final f2=await tester.startGesture(p2,pointer:6);
    await f2.moveBy(const Offset(20,30));await tester.pump();
    await f2.moveBy(const Offset(30,30));await tester.pump();
    await f1.up();await f2.up();await tester.pumpAndSettle();
    expect(pixels().width,greaterThan(area().width));
    await tester.tapAt(point);await tester.pump(const Duration(milliseconds:40));
    await tester.tapAt(point);await tester.pumpAndSettle();
    expect(pixels(),area());
    expect(last,before);
    expect(tester.takeException(),isNull);
    await tap(find.text(colour?'Use A':'Use B'));
    expect(find.widgetWithText(AppBar,'Compare'),findsNothing);
    expect(last,before);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
