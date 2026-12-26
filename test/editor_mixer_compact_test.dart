import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  for(final code in ['en','es'])testWidgets('Mixer retains usable localized controls at large text sizes ($code)',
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
        case 'optionPreview':
          if(call.arguments['previewChannel']=='mixer')requests.add(Map.of(call.arguments as Map));
          return png;
        case 'snapshot':case 'inkProof':return png;
        case 'sampleHue':return 3;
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
    await tap(find.text(app.tr('Color')));
    await tap(find.byTooltip('${app.tr('Color')} options'));
    final panel=find.byKey(const ValueKey('option-panel-Color'));
    for(final label in ['Advanced colour','Mixer']){
      final target=find.text(app.tr(label));
      if(target.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(target,180,scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
      }
      await tap(target);
    }
    expect(find.widgetWithText(AppBar,app.tr('Mixer')),findsOneWidget);

    tester.view.physicalSize=const Size(320,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    final photo=find.byType(Image).last;
    expect(tester.getSize(photo).shortestSide,greaterThan(0));
    await tap(photo);
    expect(find.text(app.tr('Green')),findsOneWidget);
    final hue=find.byType(Slider).first;
    await tester.ensureVisible(hue);await tester.pumpAndSettle();
    expect(hue.hitTestable(),findsOneWidget);
    expect(tester.getSize(hue).width,greaterThan(120));
    await tester.tapAt(tester.getCenter(hue)+const Offset(55,0));await tester.pumpAndSettle();
    expect(requests.last['mix9'],greaterThan(0));
    expect(tester.getSize(hue).width,greaterThan(120));
    final number=find.text('${tester.widget<Slider>(hue).value.round()}°');
    await tester.ensureVisible(number);await tester.pumpAndSettle();
    expect(number.hitTestable(),findsOneWidget);
    expect(tester.getSize(number).width,greaterThan(40));
    expect(tester.takeException(),isNull);
    await tap(find.byType(Switch).last);
    expect(requests.last['gamutWarning'],true);
    await tap(find.text(app.tr('Apply')));
    expect(last['mix9'],greaterThan(0));
    expect(last['mix0'],0);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
