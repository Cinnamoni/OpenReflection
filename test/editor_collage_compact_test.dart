// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Collage tools remain accessible at narrow width and large text',(tester)async{
    tester.view.physicalSize=const Size(320,640);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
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
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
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
    await waitFor(()=>keeps>0&&find.text('Open in editor').evaluate().isNotEmpty);
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    final board=find.byKey(const Key('collage-board'));
    Future<void> tapVisible(Finder finder)async{
      await tester.ensureVisible(finder);await tester.pumpAndSettle();
      expect(finder.hitTestable(),findsOneWidget);
      await tester.tap(finder);await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);
    }
    expect(tester.getSize(board).shortestSide,greaterThan(0));
    await tapVisible(find.text('Photo'));
    await tapVisible(find.byTooltip('Previous position'));
    expect(find.text('3 / 3'),findsOneWidget);
    await tapVisible(find.byTooltip('Remove photo'));
    expect(find.text('2 / 2'),findsOneWidget);
    await tapVisible(find.text('Spacing'));
    await tapVisible(find.text('Corners'));
    expect(tester.widget<Slider>(find.byType(Slider)).max,80);
    await tester.tapAt(tester.getCenter(find.byType(Slider)));await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    await tapVisible(find.text('Paper'));
    await tester.scrollUntilVisible(find.text('Sand'),120,scrollable:find.descendant(
      of:find.byType(ListView).last,matching:find.byType(Scrollable)));
    await tapVisible(find.text('Sand'));
    await tapVisible(find.text('Layout'));
    final list=find.byType(ListView).last;
    await tester.scrollUntilVisible(find.text('Pinned'),150,scrollable:find.descendant(
      of:list,matching:find.byType(Scrollable)));
    await tapVisible(find.text('Pinned'));
    await tapVisible(find.byTooltip('Shuffle'));
    expect(tester.getSize(board).shortestSide,greaterThan(0));
    await tester.runAsync(()async{await tester.tap(find.text('Open in editor'));});
    await waitFor(()=>designs==1&&renders>0&&sharedCount==null);
    await tester.pumpAndSettle();
    expect(crops.map((c)=>c['id']),[2,3]);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
