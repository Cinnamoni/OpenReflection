// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Shadow inspection legends and controls fit 320px at 200% text',(tester)async{
    tester.view.physicalSize=const Size(320,780);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng();
    final recipes=<Map>[];
    final saved=jsonEncode({'edit':{...app.editorDefaults(1),'Dither':1},'past':[],'future':[]});
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','advanced':true,
          'Profile':['Default','Anime','Manga','People'],'defaultColor':1,
          'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive','Adaptive ordered','No Dithering'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
        case 'projects':return [['a',1700000000000,png]];
        case 'openProject':return saved;
        case 'source':return [77,800,1000,1];
        case 'optionPreview':case 'snapshot':return png;
        case 'shadowProof':recipes.add(Map.of(call.arguments as Map));return {'texture':93};
        case 'render':return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'saveProject':return true;
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{await tester.ensureVisible(f.last);await tester.pumpAndSettle();await tester.tap(f.last);await tester.pumpAndSettle();}
    final resume=find.byKey(const ValueKey('home-continue-project'));
    if(resume.evaluate().isEmpty){await tester.scrollUntilVisible(resume,150,scrollable:find.byType(Scrollable).first);}
    await tap(resume);
    await tap(find.byTooltip('Tools'));
    final tool=find.text('Shadow inspection');
    if(tool.hitTestable().evaluate().isEmpty){await tester.scrollUntilVisible(tool,150,scrollable:find.byType(Scrollable).last);}
    await tap(tool);
    expect(find.widgetWithText(AppBar,'Shadow inspection'),findsOneWidget);
    expect(recipes,hasLength(1));
    expect(tester.takeException(),isNull);
    final endpoints=find.widgetWithText(CheckboxListTile,'Mark black/white endpoints');
    await tester.scrollUntilVisible(endpoints,100,scrollable:find.byType(Scrollable).last);
    await tap(endpoints);
    expect(recipes.last['shadowEndpoints'],true);
    expect(find.text('Black/white endpoints'),findsOneWidget);
    expect(tester.takeException(),isNull);
    final legend=find.text('Black/white endpoints');
    await tester.ensureVisible(legend);await tester.pumpAndSettle();
    expect(tester.getRect(legend).right,lessThanOrEqualTo(304));
    final done=find.widgetWithText(FilledButton,'Done');
    await tester.scrollUntilVisible(done,100,scrollable:find.byType(Scrollable).last);
    await tap(done);
    expect(find.widgetWithText(AppBar,'Shadow inspection'),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
