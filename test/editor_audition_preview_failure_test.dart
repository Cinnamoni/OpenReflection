import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

// Regression: native may fail to encode a strip thumbnail or the selected proof.
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  testWidgets('Live audition handles a missing thumbnail and failed selected proof',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    int mainRequests=0;
    bool failedThumb=false;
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
        case 'settings':return {'proEdit':true,'presets':'{}','hardware':'skipper'};
        case 'setting':return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':
          final args=call.arguments as Map;
          if(args['proofSlot']=='audition'){
            mainRequests++;
            if(mainRequests==1)return Uint8List(0);
            return {'texture':90};
          }
          if(args['previewWidth']==120&&!failedThumb){
            failedThumb=true;return Uint8List(0);
          }
          return png;
        case 'snapshot':return png;
        case 'inkProof':return png;
        case 'closeOptions':return null;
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
    await tap(find.text('Looks'));
    await tap(find.byTooltip('Looks options'));
    await tap(find.byTooltip('Try options live'));
    final audition=find.widgetWithText(AppBar,'Try options live');
    expect(audition,findsOneWidget);
    final before=Map.of(last);
    final apply=find.widgetWithText(FilledButton,'Apply');
    expect(failedThumb,isTrue);
    expect(find.byIcon(Icons.broken_image_outlined),findsOneWidget,reason:'An empty thumbnail is unavailable, not a decodable image');
    expect(tester.takeException(),isNull);
    expect(find.text('Retry preview'),findsOneWidget);
    expect(tester.widget<FilledButton>(apply).onPressed,isNull);
    await tap(find.text('Retry preview'));
    expect(mainRequests,2);
    expect(find.byWidgetPredicate((w)=>w is Texture&&w.textureId==90),findsOneWidget);
    expect(tester.widget<FilledButton>(apply).onPressed,isNotNull);
    expect(last,before);
    await tap(find.text('Cancel'));
    expect(audition,findsNothing);expect(last,before);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
