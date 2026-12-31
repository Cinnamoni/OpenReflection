// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async{await app.loadLanguagePacks();});
  for(final chooseDither in [false,true])
  testWidgets('Lab colour comparison preserves the selected dither and pixel mode ($chooseDither)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final labProofs=<Map>[];
    Map last={};
    final catalog={
      'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
      'defaultColor':1,'Color':['Off','Skipper','Amber Light'],
      'Dither':['Profile default','Adaptive','Adaptive ordered','No Dithering'],
      'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'projectTags':'{}',
    };
    final state=jsonEncode({'edit':{...app.editorDefaults(1),'PC-98':1,'Pixel size':6,
      'Dither':0,'Brightness':12},'past':[],'future':[]});
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return catalog;
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
        case 'projects':return [['a',1700000000000,png]];
        case 'openProject':return state;
        case 'source':return [77,800,1000,1];
        case 'optionPreview':case 'snapshot':return png;
        case 'inkProof':
          final args=Map.of(call.arguments as Map);
          if(args.containsKey('labIndex'))labProofs.add(args);
          return png;
        case 'render':
          last=Map.of(call.arguments as Map);
          return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'saveProject':return true;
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
    await tap(find.byKey(const ValueKey('home-continue-project')));
    expect(last['PC-98'],1);expect(last['Pixel size'],6);
    await tap(find.byTooltip('Tools'));await tap(find.text('Lab'));
    expect(find.widgetWithText(AppBar,'Lab'),findsOneWidget);
    final before=Map.of(labProofs.firstWhere((p)=>p['labIndex']==0));
    expect(before['PC-98'],1);expect(before['Pixel size'],6);
    await tap(find.byType(DropdownButton<int>).at(1));
    await tap(find.text('Colour · ${app.catalogDisplayName("Color","Amber Light")}'));
    final colour=Map.of(labProofs.last);
    expect(colour['labIndex'],0);expect(colour['Color'],2);
    // Selecting a colour table must be the only change, as when using the
    // actual editor's colour table picker. PC-98 changes the pattern.
    for(final e in before.entries){
      if(e.key!='Color')expect(colour[e.key],e.value,reason:'Preserve ${e.key}');
    }
    if(chooseDither){
      await tap(find.byType(DropdownButton<int>).at(2));
      await tap(find.text('Dither · ${app.catalogDisplayName("Dither","Adaptive")}'));
      expect(labProofs.last['Dither'],1);
      expect(labProofs.last['PC-98'],0,reason:'Explicit dither selection intentionally exits PC-98');
    }
    await tap(find.text('Use A'));
    expect(find.widgetWithText(AppBar,'Lab'),findsNothing);
    expect(last['Color'],2);expect(last['PC-98'],chooseDither?0:1);
    expect(last['Pixel size'],6);expect(last['Brightness'],12);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
