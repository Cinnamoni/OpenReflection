// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async{await app.loadLanguagePacks();});
  testWidgets('Lab panel distinguishes a pending preview from failure and retries safely',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final gate=Completer<Uint8List?>();
    int requests=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
          'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive',
            'Adaptive ordered','No Dithering'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':case 'snapshot':return png;
        case 'inkProof':
          if(call.arguments['labIndex']!=0)return png;
          requests++;
          if(requests==1)return gate.future;
          if(requests==2)return Uint8List(0);
          return png;
        case 'render':case 'draft':
          return {'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.text('Choose photo'));
    await tap(find.byTooltip('Tools'));
    await tap(find.text('Lab'));
    expect(find.widgetWithText(AppBar,'Lab'),findsOneWidget);
    expect(requests,1);
    final panel=tester.getRect(find.byType(GridView));
    final centre=panel.topLeft+Offset(panel.width/4,panel.height/4);
    await tester.tapAt(centre);await tester.pump(const Duration(milliseconds:350));
    await tester.tapAt(centre);await tester.pump(const Duration(milliseconds:350));
    // Selecting a pending panel is not a retry. No additional render is
    // queued until the current request has actually failed.
    expect(requests,1);
    final useA=find.widgetWithText(TextButton,'Use A');
    final sheet=find.widgetWithText(TextButton,'Test sheet');
    expect(tester.widget<TextButton>(useA).onPressed,isNull);
    expect(tester.widget<TextButton>(sheet).onPressed,isNull);
    gate.complete(null);await tester.pumpAndSettle();
    final retry=find.byTooltip('Retry preview');
    expect(retry,findsOneWidget);
    await tap(retry);await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
    expect(requests,2);
    expect(retry,findsOneWidget,reason:'Empty PNG is a failed preview');
    expect(tester.widget<TextButton>(useA).onPressed,isNull);
    expect(tester.widget<TextButton>(sheet).onPressed,isNull);
    await tap(retry);await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
    expect(requests,3);expect(retry,findsNothing);
    expect(tester.widget<TextButton>(useA).onPressed,isNotNull);
    expect(tester.widget<TextButton>(sheet).onPressed,isNotNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
