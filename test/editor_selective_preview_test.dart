import 'dart:typed_data';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  testWidgets('Selective preview failure is visible, retryable and cannot apply a stale mask',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final pending=Completer<Uint8List?>();
    final requests=<Map>[];
    int snapshots=0;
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
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'setting':return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'snapshot':
          snapshots++;
          return snapshots==1?null:png;
        case 'optionPreview':
          final args=Map.of(call.arguments as Map);
          if(args['previewChannel']!='selective')return png;
          requests.add(args);
          if(requests.length==1)return null;
          if(requests.length==3)return pending.future;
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
    await tap(find.byTooltip('Tools'));
    await tap(find.text('Switch to Pro Edit'));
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
    expect(route,findsNothing);
    expect(find.text('Preview unavailable'),findsOneWidget);
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    await openSelective();
    expect(route,findsOneWidget);

    // A missing preview after drawing must never silently claim the mask
    // is ready. Retrying uses the same brush geometry and adjustment.
    await tester.drag(find.byType(Image).last,const Offset(40,35));
    await tester.pumpAndSettle();
    expect(requests,hasLength(1));
    expect(requests.first['@count'],greaterThan(0));
    expect(find.text('Retry preview'),findsOneWidget);
    final apply=find.widgetWithText(TextButton,'Apply');
    expect(tester.widget<TextButton>(apply).onPressed,isNull);
    await tap(find.text('Retry preview'));
    expect(requests,hasLength(2));
    expect(requests.last,requests.first);
    expect(tester.widget<TextButton>(apply).onPressed,isNotNull);

    // Let an obsolete preview fail after a newer slider value succeeds.
    // It must not report a failure or disable Apply for the newer preview.
    final slider=find.byType(Slider).last;
    final before=Map.of(last);
    final previousApply=tester.widget<TextButton>(apply).onPressed!;
    tester.widget<Slider>(slider).onChanged!(20);
    // An immediately following tap can still hit the previously enabled
    // button before the new loading state is painted.
    previousApply();
    await tester.pump(const Duration(milliseconds:150));
    await tester.pump();
    expect(route,findsOneWidget,reason:'An unverified mask cannot leave Selective');
    expect(last,before);
    expect(requests,hasLength(3));
    expect(tester.widget<TextButton>(apply).onPressed,isNull);
    tester.widget<Slider>(slider).onChanged!(30);
    await tester.pumpAndSettle();
    expect(requests,hasLength(4));
    expect(tester.widget<TextButton>(apply).onPressed,isNotNull);
    pending.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('Retry preview'),findsNothing);
    expect(tester.widget<TextButton>(apply).onPressed,isNotNull);

    await tap(apply);
    expect(route,findsNothing);
    expect(last['@count'],requests.last['@count']);
    expect(last['@brightness'],30);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
