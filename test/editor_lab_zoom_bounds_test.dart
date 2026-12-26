// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  testWidgets('Lab double-tap never shrinks any proof on a high-density large display',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final sheets=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}',
          'Profile':['Default','Anime','Manga','People'],'defaultColor':1,
          'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive',
            'Adaptive ordered','No Dithering'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'setting':return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':case 'snapshot':case 'inkProof':return png;
        case 'labSheet':
          sheets.add(Map.of(call.arguments as Map));
          return png;
        case 'render':case 'draft':
          return {'texture':1200,'width':1200,'resize':'cached',
            'prepared':true,'processing':10,'display':1};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();

    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);await tester.pumpAndSettle();
      await tester.tap(finder.last);await tester.pumpAndSettle();
    }
    await tap(find.text('Choose photo'));
    await tap(find.byTooltip('Tools'));
    await tap(find.text('Switch to Pro Edit'));
    await tap(find.byTooltip('Tools'));
    final labItem=find.text('Lab');
    if(labItem.hitTestable().evaluate().isEmpty){
      await tester.scrollUntilVisible(labItem,150,scrollable:find.byType(Scrollable).last);
    }
    await tap(labItem);
    expect(find.widgetWithText(AppBar,'Lab'),findsOneWidget);
    expect(tester.takeException(),isNull);
    final photos=find.byType(Image);
    expect(photos,findsNWidgets(4));
    double zoom(int i)=>tester.widget<Transform>(find.ancestor(of:photos.at(i),
      matching:find.byType(Transform)).first).transform.storage[0];
    Future<void> doubleTap(Finder f)async{
      await tester.tap(f);await tester.pump(const Duration(milliseconds:60));
      await tester.tap(f);await tester.pumpAndSettle();
    }
    for(int i=0;i<4;i++)expect(zoom(i),1);
    await doubleTap(photos.first);
    final normal=zoom(0);
    expect(normal,inExclusiveRange(1,20.01));
    for(int i=1;i<4;i++)expect(zoom(i),normal);
    await doubleTap(photos.first);
    for(int i=0;i<4;i++)expect(zoom(i),1);
    // The panel is already displaying more physical pixels than the native
    // 1200px proof. A 1:1 inspection target must not shrink the artwork.
    tester.view.physicalSize=const Size(3840,5120);
    tester.view.devicePixelRatio=3;
    await tester.pumpAndSettle();
    expect(tester.getSize(photos.first).width*3,greaterThan(1200));
    await doubleTap(photos.first);
    for(int i=0;i<4;i++)expect(zoom(i),greaterThanOrEqualTo(1),
      reason:'The shared Lab viewport must not show blank margins');
    final center=tester.getCenter(photos.first);
    final a=await tester.startGesture(center-const Offset(35,0),pointer:5);
    final b=await tester.startGesture(center+const Offset(35,0),pointer:6);
    await a.moveBy(const Offset(-35,0));await b.moveBy(const Offset(35,0));
    await tester.pumpAndSettle();
    await a.up();await b.up();await tester.pumpAndSettle();
    expect(zoom(0),greaterThan(1));
    for(int i=1;i<4;i++)expect(zoom(i),closeTo(zoom(0),.0001));
    await tap(find.byTooltip('Reset zoom'));
    for(int i=0;i<4;i++)expect(zoom(i),1);
    await tap(find.widgetWithText(TextButton,'Test sheet'));
    expect(sheets.single,{'x':600,'y':800},reason:'Reset must restore the same native sheet crop');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
