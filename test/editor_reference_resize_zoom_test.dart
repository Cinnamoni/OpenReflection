// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final colour in [false,true])testWidgets(
      '${colour?'Colour comparison':'A/B'} retains its inspected region after the viewport rotates',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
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
      await tap(find.text('Color'));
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
    final point=portrait.topLeft+Offset(portrait.width*.20,portrait.height*.5);
    // Zoom at a point well away from the divider, then pan to an edge.
    await tester.tapAt(point);await tester.pump(const Duration(milliseconds:40));
    await tester.tapAt(point);await tester.pumpAndSettle();
    final factor=pixels().width/area().width;
    expect(factor,greaterThan(2));
    await tester.dragFrom(point,Offset(portrait.width*.95,0));await tester.pumpAndSettle();
    final inspected=region();
    expect(inspected.dx,lessThan(.25));
    final before=Map.of(last);
    // Split-screen/rotation can shrink the image area dramatically.
    tester.view.physicalSize=const Size(640,360);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(area().width,lessThan(portrait.width));
    expect(pixels().width/area().width,closeTo(factor,.001));
    expect(pixels().left,lessThanOrEqualTo(area().left+.01),reason:'Zoomed artwork must cover the resized viewport');
    expect(pixels().right,greaterThanOrEqualTo(area().right-.01));
    expect(region().dx,closeTo(inspected.dx,.001),reason:'The same source region should remain under the centre');
    expect(region().dy,closeTo(inspected.dy,.001));
    expect(last,before,reason:'Inspection never changes the actual edited crop');
    expect(tester.takeException(),isNull);
    tester.view.physicalSize=const Size(360,740);
    tester.platformDispatcher.textScaleFactorTestValue=1;
    await tester.pumpAndSettle();
    expect(region().dx,closeTo(inspected.dx,.001));
    expect(region().dy,closeTo(inspected.dy,.001));
    expect(pixels().width/area().width,closeTo(factor,.001));
    await tap(find.byTooltip('Reset zoom'));
    expect(pixels(),area());
    await tap(find.text(colour?'Use A':'Use B'));
    expect(find.widgetWithText(AppBar,'Compare'),findsNothing);
    expect(last,before);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
