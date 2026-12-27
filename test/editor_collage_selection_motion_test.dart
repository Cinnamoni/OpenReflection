// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (large,reduced,power) in [(false,false,false),(true,true,false),(false,false,true)])testWidgets('Collage choices acknowledge selection without resizing artwork (large=$large,reduced=$reduced,power=$power)',(tester)async{
    const code='en';
    tester.view.physicalSize=large?const Size(320,640):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final crops=<Map>[];
    int designs=0,keeps=0,renders=0;
    int? sharedCount=3;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':code};
        case 'settings':return {'presets':'{}','hardware':'skipper','languageCode':code,'appearance':large?'Light':'Dark',if(power)'renderBudget':'Power saving'};
        case 'projects':return [];
        case 'sharedImportCount':return sharedCount;
        case 'importSharedCollage':return [for(int i=1;i<=3;i++){'id':i,'w':2200,'h':800,'png':png}];
        case 'finishSharedImport':sharedCount=null;return null;
        case 'collageKeep':keeps++;return true;
        case 'collageCrop':crops.add(Map.of(call.arguments as Map));return png;
        case 'design':designs++;return true;
        case 'source':return [77,1200,1600,1];
        case 'draft':return {'texture':22};
        case 'render':renders++;return {'texture':33,'thumb':png};
        case 'saveProject':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.runAsync(()async{app.main();});await tester.pump();
    Future<void> waitFor(bool Function() condition)async{
      for(int i=0;i<150&&!condition();i++){
        await tester.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:15));});
        await tester.pump(const Duration(milliseconds:16));
      }
      expect(condition(),isTrue);
    }
    await waitFor(()=>keeps>0&&find.text(app.tr('Open in editor')).evaluate().isNotEmpty);
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    final board=find.byKey(const Key('collage-board'));
    Future<void> tapVisible(Finder finder)async{
      await tester.ensureVisible(finder);await tester.pumpAndSettle();
      expect(finder.hitTestable(),findsOneWidget);
      await tester.tap(finder);await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);
    }
    // Reset the persistent draft to a known layout before observing it.
    await tapVisible(find.text('Grid'));
    final grid=find.text('Grid'),columns=find.text('Columns');
    final card=find.ancestor(of:columns,matching:find.byWidgetPredicate((w)=>
      w is AnimatedContainer||w is Container&&w.decoration is BoxDecoration)).first;
    final boardBefore=tester.getRect(board),cardBefore=tester.getRect(card);
    Future<Color> pixel(Offset point)async{
      return (await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Rect.fromLTWH(point.dx,point.dy,1,1));
        try{
          final data=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
          return Color.fromARGB(data.getUint8(3),data.getUint8(0),data.getUint8(1),data.getUint8(2));
        }finally{image.dispose();}
      }))!;
    }
    Future<int> boardPixels()async{
      return (await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(tester.getRect(board));
        try{
          final raw=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
          int hash=17;for(final byte in raw)hash=(31*hash+byte)&0x7fffffff;
          return hash;
        }finally{image.dispose();}
      }))!;
    }
    final oldBoard=await boardPixels();
    final samplePoint=cardBefore.topLeft+const Offset(8,12);
    final unselected=await pixel(samplePoint);
    final prior=keeps;
    await tester.tap(columns);await tester.pump();
    expect(tester.getRect(board),boardBefore);
    expect(tester.getRect(card),cardBefore);
    expect(find.ancestor(of:columns,matching:find.byType(Semantics)).evaluate()
      .any((e)=>(e.widget as Semantics).properties.selected==true),isTrue);
    expect(find.ancestor(of:grid,matching:find.byType(Semantics)).evaluate()
      .any((e)=>(e.widget as Semantics).properties.selected==true),isFalse);
    // The layout itself has changed immediately, not after the cosmetic
    // animation. The tile highlight should settle without resizing its card.
    final first=await pixel(samplePoint);
    final firstBoard=await boardPixels();
    expect(firstBoard,isNot(oldBoard),reason:'Apply the new layout before the highlight settles');
    await tester.pump(const Duration(milliseconds:50));
    final middle=await pixel(samplePoint);
    await tester.pumpAndSettle();
    final settled=await pixel(samplePoint);
    expect(await boardPixels(),firstBoard,reason:'The decorative transition must not animate the composition');
    print('COLLAGE selection unselected=$unselected first=$first middle=$middle settled=$settled');
    expect(settled,isNot(unselected));
    if(reduced||power){
      expect(first,settled);expect(middle,settled);
    }else{
      expect(first,unselected,reason:'Start selection highlight from the current painted surface');
      expect(middle,isNot(first));expect(middle,isNot(settled));
    }
    expect(tester.getRect(board),boardBefore);
    expect(tester.getRect(card),cardBefore);
    expect(keeps,prior);expect(crops,isEmpty);expect(designs,0);expect(renders,0);
    await tapVisible(find.text('Paper'));
    await tapVisible(find.text('Porcelain'));
    final sand=find.text('Sand');
    await tester.scrollUntilVisible(sand,120,scrollable:find.descendant(
      of:find.byType(ListView).last,matching:find.byType(Scrollable)));
    await tester.ensureVisible(sand);await tester.pumpAndSettle();
    expect(sand.hitTestable(),findsOneWidget);
    final beforePaper=await boardPixels();
    await tester.tap(sand);await tester.pump();
    final afterPaper=await boardPixels();
    expect(afterPaper,isNot(beforePaper));
    await tester.pumpAndSettle();
    expect(await boardPixels(),afterPaper);
    expect(find.ancestor(of:sand,matching:find.byType(Semantics)).evaluate()
      .any((e)=>(e.widget as Semantics).properties.selected==true&&
        (e.widget as Semantics).properties.button==true),isTrue,
      reason:'Paper selection should have the same accessible acknowledgement as Layout');
    expect(crops,isEmpty);expect(designs,0);expect(renders,0);
    await tester.runAsync(()async{await tester.tap(find.text(app.tr('Open in editor')));});
    await waitFor(()=>designs==1&&renders>0&&sharedCount==null);
    await tester.pumpAndSettle();
    expect(crops.map((c)=>c['id']),[1,2,3]);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
