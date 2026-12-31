// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  testWidgets('Mixer recovers from a failed preview and can apply after native cleanup fails',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    int previews=0,closes=0;
    bool exiting=false;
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
        case 'optionPreview':
          if(call.arguments['previewChannel']=='mixer'){
            previews++;
            if(previews==1)return Uint8List(0);
          }
          return png;
        case 'snapshot':return png;
        case 'inkProof':return png;
        case 'sampleHue':return 3;
        case 'closeOptions':
          if(exiting){closes++;throw PlatformException(code:'cleanup');}
          return null;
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
    await tap(find.text(app.tr('Color')));
    await tap(find.byTooltip('Colour options'));
    final panel=find.byKey(const ValueKey('option-panel-Color'));
    for(final label in ['Advanced colour','Mixer']){
      final target=find.text(label);
      if(target.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(target,180,scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
      }
      await tap(target);
    }
    expect(find.widgetWithText(AppBar,'Mixer'),findsOneWidget);

    final before=Map.of(last);
    expect(previews,1);
    expect(find.text('Retry preview'),findsOneWidget,reason:'Empty preview is unavailable, not a decodable image');
    expect(tester.takeException(),isNull);
    await tap(find.text('Retry preview'));
    expect(previews,2);
    expect(find.text('Retry preview'),findsNothing);
    await tap(find.byType(Image).last);
    expect(find.text('Green'),findsOneWidget);
    final hue=find.byType(Slider).first;
    await tester.drag(hue,const Offset(48,0));
    await tester.pumpAndSettle();
    exiting=true;
    await tap(find.text('Apply'));
    expect(closes,greaterThan(0));
    expect(find.widgetWithText(AppBar,'Mixer'),findsNothing);
    expect(last['mix9'],greaterThan(0));
    for(final e in before.entries){
      if(e.key!='mix9')expect(last[e.key],e.value,reason:'Mixer must preserve ${e.key}');
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
