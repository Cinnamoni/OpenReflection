// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final removed in [0,2])testWidgets('Removing photo $removed interrupts its held collage crop without affecting the remaining photos',(tester)async{
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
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
    final board=find.byKey(const Key('collage-board'));
    final rect=tester.getRect(board);
    final last=app.collagePlan(3,0,42,20,0)[removed].frame.center;
    final point=rect.topLeft+Offset(last.dx*rect.width/1200,last.dy*rect.height/1600);
    await tester.tapAt(point);await tester.pumpAndSettle();
    expect(find.text('${removed+1} / 3'),findsOneWidget);
    final finger=await tester.startGesture(point,pointer:5);
    await finger.moveBy(const Offset(28,0));await tester.pump(const Duration(milliseconds:16));
    await finger.moveBy(const Offset(22,0));await tester.pump(const Duration(milliseconds:16));
    // A second finger removes the selected photo while the original crop
    // gesture still has a live recognizer and the old frame index.
    await tester.tap(find.byTooltip('Remove photo'),pointer:6);await tester.pump();
    expect(find.text('${removed==0?1:2} / 2'),findsOneWidget);
    await finger.moveBy(const Offset(24,0));await tester.pump(const Duration(milliseconds:16));
    expect(tester.takeException(),isNull);
    await finger.up();await tester.pumpAndSettle();
    await tester.runAsync(()async{await tester.tap(find.text('Open in editor'));});
    await waitFor(()=>find.text('Done').evaluate().isNotEmpty&&designs==1&&renders>0&&sharedCount==null);
    await tester.pumpAndSettle();
    expect(crops.map((c)=>c['id']),[for(int id=1;id<=3;id++)if(id!=removed+1)id]);
    for(final crop in crops){
      expect((crop['left']+crop['right'])/2,closeTo(.5,.00001));
      expect((crop['top']+crop['bottom'])/2,closeTo(.5,.00001));
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
