// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  for(final tool in ['Linear','Radial'])
  testWidgets('Selective $tool gradient survives a stationary tap and cancel',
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

    // A stationary tap is not a gradient; it must not replace an existing
    // two-point mask with a single point that the native renderer ignores.
    await tap(find.text(tool));
    await tester.drag(find.byType(Image).last,const Offset(50,55));
    await tester.pumpAndSettle();
    expect(requests.last['@count'],2);
    final gradient=Map.of(requests.last);
    final count=requests.length;
    await tester.tap(find.byType(Image).last);
    await tester.pumpAndSettle();
    expect(requests.length,count,reason:'a tap must not replace or rerender the gradient');
    final gesture=await tester.startGesture(tester.getCenter(find.byType(Image).last));
    await tester.pump();
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(requests.length,count,reason:'a cancelled pointer must not replace the gradient');
    expect(requests.last,gradient);
    expect(tester.widget<TextButton>(apply).onPressed,isNotNull);

    await tap(apply);
    expect(route,findsNothing);
    expect(last['@count'],requests.last['@count']);
    expect(last['@tool'],tool=='Linear'?1:2);
    expect(last['@x0'],gradient['@x0']);
    expect(last['@y1'],gradient['@y1']);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
