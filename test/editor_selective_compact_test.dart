// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  for(final code in ['en','ar'])
  testWidgets('Selective remains usable with compact localized large-text controls ($code)',
      (tester) async {
    tester.view.physicalSize=const Size(480,840);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final requests=<Map>[];
    Map last={};
    final catalog={
      'languageCode':code,'optionShelf':'{}','Profile':['Default','Anime','Manga','Golden Hour','People','Cel Shade'],
      'defaultColor':1,'Color':['Off','Skipper','Amber Light'],
      'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered',
        'Serpentine Jarvis','No Dithering'],
      'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[4],
    };
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':return catalog;
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'languageCode':code};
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
    await tap(find.text(app.tr('Choose photo')));
    Future<void> openSelective()async{
      await tap(find.text(app.tr('Adjust')));
      await tap(find.byTooltip('${app.tr('Adjust')} options'));
      final menu=find.byKey(const PageStorageKey<String>('editor-menu-true-Adjust'));
      final scroll=find.descendant(of:menu,matching:find.byType(Scrollable)).first;
      ScrollPosition position()=>tester.state<ScrollableState>(scroll).position;
      expect(position().maxScrollExtent,greaterThan(0));
      position().jumpTo(position().maxScrollExtent/2);
      await tester.pumpAndSettle();
      final saved=position().pixels;
      Navigator.of(tester.element(menu)).pop();
      await tester.pumpAndSettle();
      await tap(find.byTooltip('${app.tr('Adjust')} options'));
      expect(position().pixels,closeTo(saved,1));
      position().jumpTo(0);
      await tester.pumpAndSettle();
      final item=find.text(app.tr('Selective'));
      if(item.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(item,150,scrollable:find.byType(Scrollable).last);
      }
      await tap(item);
    }
    final route=find.widgetWithText(AppBar,app.tr('Selective'));
    await openSelective();
    expect(route,findsOneWidget);
    final apply=find.widgetWithText(TextButton,app.tr('Apply'));

    tester.view.physicalSize=const Size(320,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    expect(app.currentLanguage.code,code);
    final image=find.byType(Image).last;
    expect(tester.getSize(image).shortestSide,greaterThan(0));
    await tap(find.text('${app.tr('brightness')} ▾'));
    await tap(find.text(app.tr('saturation')));
    final slider=find.byType(Slider).last;
    expect(tester.getSize(slider).width,greaterThan(120));
    await tester.tapAt(tester.getCenter(slider)+const Offset(65,0));await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value,isNot(0));
    expect(requests.last['@saturation'],tester.widget<Slider>(slider).value);
    await tester.drag(image,const Offset(20,30));await tester.pumpAndSettle();
    expect(requests.last['@count'],greaterThan(0));
    expect(tester.takeException(),isNull);
    expect(tester.widget<TextButton>(apply).onPressed,isNotNull);
    await tap(apply);
    expect(route,findsNothing);
    expect(last['@count'],greaterThan(0));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
