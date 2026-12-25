// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  for(final stale in [false,true])
  testWidgets('Snapshot encoding error belongs only to its current Selective request (stale=$stale)',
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
          return snapshots==1?pending.future:png;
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
    final before=Map.of(last);
    await openSelective();
    expect(snapshots,1);
    expect(route,findsNothing);
    if(stale){
      // No editor change: a new tool is now frontmost.
      await tap(find.byTooltip('Tools'));
      expect(find.text('History'),findsOneWidget);
    }
    pending.completeError(PlatformException(code:'obsolete-snapshot'));
    await tester.pumpAndSettle();
    expect(route,findsNothing);
    if(stale){
      expect(find.text('History'),findsOneWidget);
      expect(find.text('Preview unavailable',skipOffstage:false),findsNothing);
      expect(find.textContaining('obsolete-snapshot',skipOffstage:false),findsNothing,
        reason:'A native error from a superseded request must not interrupt the newer tool');
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(find.textContaining('obsolete-snapshot'),findsNothing);
    }else{
      expect(find.text('Preview unavailable'),findsOneWidget);
      await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    }
    expect(last,before);
    await openSelective();
    // Failure must not be cached; reopening retries the same edit.
    expect(snapshots,2);
    expect(route,findsOneWidget);
    await tester.drag(find.byType(Image).last,const Offset(40,35));
    await tester.pumpAndSettle();
    expect(requests.single['@count'],greaterThan(0));
    await tap(find.widgetWithText(TextButton,'Apply'));
    expect(route,findsNothing);
    expect(last['@count'],requests.single['@count']);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
