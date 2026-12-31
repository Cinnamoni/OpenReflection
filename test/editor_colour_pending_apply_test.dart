// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final side in ['A','B'])
  testWidgets('Colour comparison only applies the verified pair (Use $side)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),pending=Completer<Object?>();
    final proofs=<Map>[];
    int renders=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Manga','People'],
          'defaultColor':1,'Color':['Off','Skipper','Cel Colour','Amber Light'],
          'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'optionPreview':case 'snapshot':return png;
        case 'inkProof':
          proofs.add(Map.of(call.arguments as Map));
          if(proofs.length==3)return pending.future;
          return {'texture':call.arguments['proofSlot']=='a'?91:92};
        case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'saveProject':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Adjust'));
    await tap(find.byTooltip('Brightness +1'));
    await tap(find.text(app.tr('Color')));
    await tap(find.byTooltip('Compare colours'));
    final route=find.byType(app.ColourComparison);
    final use=find.widgetWithText(FilledButton,'Use $side');
    expect(route,findsOneWidget);
    expect(proofs,hasLength(2));
    final before=Map.of(last),count=renders;
    // The colour comparison is an independent route from Auto. Its own
    // proof failure must not lose our chosen inspection region or divider.
    final artwork=find.byWidgetPredicate((w)=>w is Texture&&w.textureId==92);
    final viewport=find.ancestor(of:artwork,matching:find.byWidgetPredicate(
      (w)=>w is GestureDetector&&w.onScaleStart!=null)).first;
    Rect area()=>tester.getRect(viewport);
    Rect pixels()=>tester.getRect(artwork);
    Offset region(){
      final bounds=pixels(),centre=area().center;
      return Offset((centre.dx-bounds.left)/bounds.width,(centre.dy-bounds.top)/bounds.height);
    }
    final point=area().topLeft+Offset(area().width*.20,area().height*.25);
    await tester.tapAt(point);await tester.pump(const Duration(milliseconds:40));
    await tester.tapAt(point);await tester.pumpAndSettle();
    final factor=pixels().width/area().width,inspected=region();
    expect(factor,greaterThan(2));expect(inspected.dx,lessThan(.4));
    await tester.tap(find.byKey(const ValueKey('compare-axis')));await tester.pumpAndSettle();
    final divider=find.byIcon(Icons.swap_vert);
    expect(divider,findsOneWidget);
    await tester.drag(divider,Offset(0,area().height*.17));await tester.pumpAndSettle();
    final split=(tester.getCenter(divider).dy-area().top)/area().height;
    expect(split,greaterThan(.6));
    final oldUse=tester.widget<FilledButton>(use).onPressed!;
    final dropdown=tester.widget<DropdownButton<int>>(find.byType(DropdownButton<int>).at(side=='A'?0:1));
    dropdown.onChanged!(3);
    // The previous painted action must not commit the newly selected ID.
    oldUse();
    await tester.pump();await tester.pump(const Duration(milliseconds:350));
    expect(route,findsOneWidget,reason:'A pending colour proof cannot be applied');
    expect(last,before);
    expect(renders,count);
    expect(proofs,hasLength(3));
    expect(proofs.last['Color'],3);
    expect(tester.widget<FilledButton>(use).onPressed,isNull);
    pending.complete(null);await tester.pumpAndSettle();
    final retry=find.text('Retry preview');
    expect(retry,findsOneWidget);
    oldUse();await tester.pumpAndSettle();
    expect(route,findsOneWidget);
    expect(last,before);
    await tap(retry);
    expect(proofs,hasLength(5));
    expect(tester.widget<FilledButton>(use).onPressed,isNotNull);
    expect(divider,findsOneWidget,reason:'Retry must retain the colour comparison axis');
    expect(pixels().width/area().width,closeTo(factor,.001));
    expect(region().dx,closeTo(inspected.dx,.001));
    expect(region().dy,closeTo(inspected.dy,.001));
    expect((tester.getCenter(divider).dy-area().top)/area().height,closeTo(split,.001));
    oldUse();await tester.pumpAndSettle();
    expect(route,findsOneWidget,reason:'An old action cannot approve a later completed proof');
    expect(last,before);
    await tap(use);
    expect(route,findsNothing);
    expect(last['Color'],3);
    expect(renders,count+1);
    for(final e in before.entries){
      if(e.key!='Color')expect(last[e.key],e.value,reason:'Only colour may change');
    }
    await tap(find.byTooltip('Undo'));
    expect(last,before);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
