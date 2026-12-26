// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  for(final action in ['Clear mask','Linear','Radial'])
  testWidgets('Selective $action cancels a held brush before it can modify the new mask',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final requests=<Map>[];
    Map last={};
    final catalog={
      'optionShelf':'{}','Profile':['Default','Anime','Manga','Golden Hour','People','Cel Shade'],
      'defaultColor':1,'Color':['Off','Skipper','Amber Light'],
      'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered',
        'Serpentine Jarvis','No Dithering'],
      'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[4],
    };
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':return catalog;
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
        case 'setting':return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'snapshot':return png;
        case 'optionPreview':
          final args=Map.of(call.arguments as Map);
          if(args['previewChannel']!='selective')return png;
          requests.add(args);
          return png;
        case 'inkProof':return png;
        case 'render':
          last=Map.of(call.arguments as Map);
          return {'texture':1200,'width':1200,'resize':'cached','prepared':true,
            'processing':10,'display':1};
        case 'draft':
          return {'texture':300,'width':300,'resize':'cached','prepared':true,
            'processing':10,'display':1};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();

    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);
      await tester.pumpAndSettle();
      await tester.tap(finder.last);
      await tester.pumpAndSettle();
    }
    await tap(find.text('Choose photo'));
    Future<void> openSelective()async{
      await tap(find.text('Adjust'));
      await tap(find.byTooltip('Adjust options'));
      final item=find.text('Selective');
      if(item.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(item,150,scrollable:find.byType(Scrollable).last);
      }
      await tap(item);
    }
    final route=find.widgetWithText(AppBar,'Selective');
    await openSelective();
    expect(route,findsOneWidget);
    final apply=find.widgetWithText(TextButton,'Apply');

    final image=find.byType(Image).last;
    final finger=await tester.startGesture(tester.getCenter(image),pointer:5);
    await finger.moveBy(const Offset(24,15));await tester.pump(const Duration(milliseconds:16));
    await finger.moveBy(const Offset(16,10));await tester.pump(const Duration(milliseconds:16));
    // A second finger explicitly clears the mask or switches the tool.
    final control=action=='Clear mask'?find.byTooltip(action):find.text(action);
    await tester.tap(control,pointer:6);await tester.pump();
    // The previous recognizer can still send events. They cannot create
    // pixels in a cleared mask or a one-ended gradient in the new tool.
    await finger.moveBy(const Offset(22,20));await tester.pump(const Duration(milliseconds:16));
    expect(tester.takeException(),isNull);
    await finger.up();await tester.pumpAndSettle();
    expect(requests,isNotEmpty);
    expect(requests.last['@count'],0,reason:'The explicit clear or tool switch must win');
    expect(requests.last.keys.where((key)=>RegExp(r'^@(x|y|break)\d+$').hasMatch(key as String)),isEmpty);
    expect(tester.widget<TextButton>(apply).onPressed,isNotNull);

    // A fresh stroke is still usable under the selected tool, and the
    // final editor render receives only its complete, verified geometry.
    await tester.drag(image,const Offset(50,55));await tester.pumpAndSettle();
    final mask=Map.of(requests.last);
    expect(mask['@count'],action=='Clear mask'?greaterThan(0):2);
    expect(mask['@tool'],action=='Clear mask'?0:action=='Linear'?1:2);
    for(int i=0;i<(mask['@count'] as num).toInt();i++){
      expect(mask['@x$i'],isNotNull);expect(mask['@y$i'],isNotNull);
    }
    await tap(apply);
    expect(route,findsNothing);
    expect(last['@count'],mask['@count']);
    expect(last['@tool'],mask['@tool']);
    expect(last['@x0'],mask['@x0']);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
