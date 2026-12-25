// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final size in [const Size(320,400),const Size(640,360)])
  testWidgets('Ready and Review retain artwork and controls in a short window ($size)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Cel Shade','Skipper Balanced'],'Color':['Off','Skipper'],
          'defaultColor':1,'languageCode':'en','Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'full':[1],'projectTags':'{}'};
        case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':'{}','confirmSend':true};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [11,800,1000,1];
        case 'render':return {'texture':33,'thumb':png};
        case 'draft':return {'texture':22};
        case 'snapshot':return png;
        case 'saveProject':case 'releaseSource':return true;
        case 'send':return {'busy':false,'accepted':false,'text':'Connection lost. Move closer and retry.','percent':-1,'log':''};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton,'Done'));await tester.pumpAndSettle();
    tester.view.physicalSize=size;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    final send=find.byKey(const ValueKey('gallery-send'));
    expect(tester.takeException(),isNull);
    expect(send.hitTestable(),findsOneWidget);
    final image=find.byWidgetPredicate((w)=>w is Texture&&w.textureId==33);
    expect(image,findsOneWidget);
    expect(tester.getSize(image).height,greaterThan(65),reason:'Ready must leave room for the actual image');
    expect(image.hitTestable(),findsOneWidget);
    final caption=find.text('Final frame preview');
    final hardware=find.text('Skipper · 13.3″');
    for(final item in [caption,hardware,find.text('Edit')]){
      await tester.ensureVisible(item);await tester.pumpAndSettle();
      expect(item.hitTestable(),findsOneWidget,reason:'Metadata and editing controls remain scrollable');
      expect(send.hitTestable(),findsOneWidget,reason:'Primary action must stay within reach');
    }
    await tester.tap(send);await tester.pumpAndSettle();
    expect(find.byType(app.Review),findsOneWidget);
    expect(tester.takeException(),isNull);
    final artwork=find.byType(Image).first;
    expect(tester.getSize(artwork).height,greaterThan(65));
    expect(artwork.hitTestable(),findsOneWidget);
    final primary=find.byKey(const ValueKey('transfer-primary'));
    expect(primary.hitTestable(),findsOneWidget);
    for(final item in [caption,hardware]){
      await tester.ensureVisible(item);await tester.pumpAndSettle();
      expect(item.hitTestable(),findsOneWidget);
      expect(primary.hitTestable(),findsOneWidget);
    }
    await tester.tap(primary);await tester.pumpAndSettle();
    final message=find.text('Connection lost. Move closer and retry.');
    expect(message,findsOneWidget);
    await tester.ensureVisible(message);await tester.pumpAndSettle();
    expect(message.hitTestable(),findsOneWidget,reason:'Transfer errors must remain readable');
    expect(primary.hitTestable(),findsOneWidget);
    expect(find.text('Retry'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
