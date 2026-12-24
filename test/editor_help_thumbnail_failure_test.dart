// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  testWidgets('Context help retries a missing thumbnail instead of caching an invalid image',(tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    int defaultRequests=0,currentRequests=0,renders=0;
    Map last={};
    Map texture()=>{'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','Golden Hour','People','Cel Shade'],
          'defaultColor':1,'Color':['Off','Skipper','Amber Light'],
          'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','Serpentine Jarvis','No Dithering'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[4]};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'setting':return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'snapshot':return png;
        case 'optionPreview':
          final args=call.arguments as Map;
          if(args['previewWidth']==120&&args.containsKey('projectId')){
            if(args['Brightness']==0){
              defaultRequests++;
              if(defaultRequests==1)return Uint8List(0);
            }else{currentRequests++;}
          }
          return png;
        case 'render':renders++;last=Map.of(call.arguments as Map);return texture();
        case 'draft':return texture();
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
    await tap(find.text('Adjust'));
    await tap(find.byTooltip('Brightness +1'));
    expect(last['Brightness'],1);
    final before=Map.of(last),count=renders;
    Future<void> help()async{
      await tester.longPress(find.text('Adjust').hitTestable().last);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog),findsOneWidget);
      expect(find.text('Current'),findsOneWidget);
    }
    final dialog=find.byType(AlertDialog);
    await help();
    expect(defaultRequests,1);expect(currentRequests,1);
    expect(find.descendant(of:dialog,matching:find.byIcon(Icons.photo_outlined)),findsOneWidget,
      reason:'Empty thumbnail must fall back to the placeholder, not an image decode');
    expect(tester.takeException(),isNull);
    await tap(find.text('Close'));
    await help();
    expect(defaultRequests,2,reason:'The failed thumbnail must be requested again');
    expect(currentRequests,1,reason:'Successful thumbnails can be reused');
    expect(find.descendant(of:dialog,matching:find.byIcon(Icons.photo_outlined)),findsNothing);
    await tap(find.text('Close'));
    expect(last,before);expect(renders,count);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
