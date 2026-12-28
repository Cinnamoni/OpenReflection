// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (size,scale,code) in [(const Size(640,360),1.0,'en'),(const Size(640,360),2.0,'ar'),(const Size(390,844),1.0,'en')])
  testWidgets('Collage keeps the board and controls visible ($size,scale=$scale,$code)',(tester)async{
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    tester.view.padding=const FakeViewPadding(top:24,bottom:24);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng(),crops=<Map>[];
    final firstCrop=Completer<Uint8List>();
    int designs=0,keeps=0,renders=0;
    int? sharedCount=3;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':code};
        case 'settings':return {'presets':'{}','hardware':'skipper','languageCode':code,'appearance':scale>1?'Light':'Dark'};
        case 'projects':return [];
        case 'sharedImportCount':return sharedCount;
        case 'importSharedCollage':return [for(int i=1;i<=3;i++){'id':i,'w':2200,'h':800,'png':png}];
        case 'finishSharedImport':sharedCount=null;return null;
        case 'collageKeep':keeps++;return true;
        case 'collageCrop':crops.add(Map.of(call.arguments as Map));return crops.length==1?firstCrop.future:png;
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
    tester.view.physicalSize=size;
    tester.platformDispatcher.textScaleFactorTestValue=scale;
    if(size.width>size.height)tester.view.padding=const FakeViewPadding(left:24,right:12,bottom:20);
    await tester.pumpAndSettle();
    final board=find.byKey(const Key('collage-board')),open=find.text(app.tr('Open in editor'));
    final initial=tester.getRect(board);
    print('COLLAGE $size $scale board=$initial action=${tester.getRect(open)}');
    expect(initial.shortestSide,greaterThan(100),reason:'The composition should not disappear in a short window');
    expect(board.hitTestable(),findsOneWidget);expect(open.hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
    Future<void> tapVisible(Finder f)async{
      await tester.ensureVisible(f);await tester.pumpAndSettle();
      expect(f.hitTestable(),findsOneWidget);
      await tester.tap(f);await tester.pumpAndSettle();
      expect(tester.getRect(board),initial);
      expect(open.hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
    }
    await tapVisible(find.text('Grid'));
    if(size.width>size.height){
      await tapVisible(find.text(app.tr('Spacing')));
      await tapVisible(find.text('Corners'));
      expect(tester.widget<Slider>(find.byType(Slider)).max,80);
      await tapVisible(find.text(app.tr('Paper')));
      await tapVisible(find.text('Porcelain'));
      await tapVisible(find.text(app.tr('Layout')));
      final list=find.byType(ListView).last;
      await tester.scrollUntilVisible(find.text('Pinned'),120,
        scrollable:find.descendant(of:list,matching:find.byType(Scrollable)));
      await tapVisible(find.text('Pinned'));
      await tapVisible(find.byTooltip(app.tr('Shuffle')));
      await tester.scrollUntilVisible(find.text('Grid'),-120,
        scrollable:find.descendant(of:list,matching:find.byType(Scrollable)));
      await tapVisible(find.text('Grid'));
    }
    await tapVisible(find.text(app.tr('Photo')));
    final zoom=find.byType(Slider);
    await tester.ensureVisible(zoom);await tester.pumpAndSettle();
    expect(zoom.hitTestable(),findsOneWidget);
    await tester.tapAt(tester.getCenter(zoom));await tester.pumpAndSettle();
    expect(tester.widget<Slider>(zoom).value,greaterThan(1));
    await tapVisible(find.byTooltip(app.tr('Next position')));
    expect(find.text('2 / 3'),findsOneWidget);
    await tapVisible(find.byTooltip(app.tr('Previous position')));
    expect(find.text('1 / 3'),findsOneWidget);
    expect(tester.widget<Slider>(zoom).value,greaterThan(1),reason:'Crop follows the selected photo');
    expect(crops,isEmpty);expect(designs,0);expect(renders,0);
    // Confirm a pending native crop retains the artwork and anchors the action.
    await tester.tap(open);await tester.pump();
    await waitFor(()=>crops.length==1);
    expect(tester.getRect(board),initial);
    expect(find.byTooltip(app.tr('Next position')).hitTestable(),findsNothing);
    expect(find.byTooltip(app.tr('Remove photo')).hitTestable(),findsNothing);
    final button=find.ancestor(of:open,matching:find.byWidgetPredicate((w)=>w is FilledButton)).first;
    expect(tester.widget<FilledButton>(button).onPressed,isNull);
    final progress=find.text(app.trFormat('Preparing photo {current} of {total}',{'current':1,'total':3}));
    expect(progress,findsOneWidget);
    if(size.width>size.height){
      final clip=find.ancestor(of:progress,matching:find.byType(SingleChildScrollView)).first;
      final viewport=tester.getRect(clip),text=tester.getRect(progress);
      expect(text.top,greaterThanOrEqualTo(viewport.top-.1));
      if(text.bottom>viewport.bottom+.1){
        await tester.dragFrom(viewport.center,const Offset(0,-300));await tester.pumpAndSettle();
        expect(tester.getRect(progress).bottom,lessThanOrEqualTo(viewport.bottom+.1));
        expect(tester.getRect(board),initial);
      }
    }
    firstCrop.complete(png);
    await waitFor(()=>designs==1&&renders>0&&sharedCount==null);
    await tester.pumpAndSettle();
    expect(crops.map((c)=>c['id']),[1,2,3]);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
