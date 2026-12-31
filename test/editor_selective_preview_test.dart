import 'dart:typed_data';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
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

  for(final language in ['en','ar'])testWidgets('Windows Selective uses an aligned desktop dock and retains the mask on reflow ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng(),previews=<Map>[],renders=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','proEdit':true,'languageCode':language};
        case 'projects':case 'list':return [];
        case 'pick':case 'saveProject':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':return png;
        case 'optionPreview':
          final args=Map.of(call.arguments as Map);
          if(args['previewChannel']=='selective')previews.add(args);
          return png;
        case 'draft':return {'texture':300};
        case 'render':renders.add(Map.of(call.arguments as Map));return {'texture':1200,'thumb':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.byKey(const ValueKey('windows-mode-pro')));
    await tap(find.byKey(const ValueKey('windows-section-Adjust')));
    final selective=find.byKey(const ValueKey('windows-pro-selective'));
    if(selective.evaluate().isEmpty){
      final inspector=find.descendant(of:find.byKey(const PageStorageKey('windows-adjustment-list')),
        matching:find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(selective,200,scrollable:inspector);
    }
    await tap(selective);
    final route=find.widgetWithText(AppBar,app.tr('Selective'));
    final dock=find.byKey(const ValueKey('windows-selective-dock'));
    final controls=find.byKey(const ValueKey('windows-selective-controls'));
    final proof=find.byType(Image).last;
    expect(route,findsOneWidget);
    tester.view.physicalSize=const Size(900,800);await tester.pumpAndSettle();
    expect(dock,findsOneWidget);
    expect(tester.getRect(dock).overlaps(tester.getRect(proof)),isFalse);
    expect(tester.getRect(controls).width,closeTo(tester.getRect(dock).width,1));
    final rectangle=tester.getRect(proof);
    await tester.dragFrom(rectangle.center,const Offset(25,25));await tester.pumpAndSettle();
    expect(previews,isNotEmpty);
    final verified=Map.of(previews.last);
    expect(verified['@count'],greaterThan(0));
    final count=previews.length,renderCount=renders.length;
    tester.view.physicalSize=const Size(560,640);tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    expect(controls,findsOneWidget);
    expect(dock,findsNothing);
    expect(previews.length,count);
    expect(renders.length,renderCount);
    final brush=find.widgetWithText(ChoiceChip,app.tr('Brush'));
    await tester.ensureVisible(brush);await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(brush).selected,isTrue);
    await tap(find.widgetWithText(TextButton,app.tr('Apply')));
    expect(route,findsNothing);
    expect(renders.last['@count'],verified['@count']);
    for(final key in verified.keys.where((k)=>k is String&&k.startsWith('@')))
      expect(renders.last[key],verified[key],reason:'Reflow cannot alter mask coordinate $key');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });

}
