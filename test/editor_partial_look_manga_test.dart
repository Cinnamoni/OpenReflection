// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  for(final viaSettings in [true,false])testWidgets(
      'Partial saved finish is validated against Manga (Settings: $viaSettings)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Map last={};
    final renders=<Map>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {
          'Profile':['Default','Manga','Skipper Balanced'],'Color':[
            'Off',...List<String>.filled(39,''),'Skipper'],'defaultColor':40,'languageCode':'en',
          'Dither':['Profile default',for(int i=1;i<25;i++)'Colour finish $i'],'Mono':['Profile default','Bayer 8 × 8'],'Texture':['Off'],'Filter':['Natural'],'full':[1],
          'projectTags':'{}',
        };
        case 'settings':return {'hardware':'skipper','appearance':'Dark','defaultProfile':'Manga','presets':jsonEncode({
          'Warm proof':{'Dither':24,'Brightness':13,'fill':0,'Border':50},
        })};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [11,800,1000,1];
        case 'render':last=Map.of(call.arguments as Map);renders.add(last);return {'texture':33,'thumb':png};
        case 'draft':return {'texture':22};
        case 'snapshot':case 'optionPreview':return png;
        case 'saveProject':case 'releaseSource':return true;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
      await tester.pumpAndSettle();
      expect(f.hitTestable(),findsOneWidget);
      await tester.tap(f);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Fill'));
    expect(last['fill'],1);
    final before=Map.of(last);
    expect(before['Color'],40);
    expect(before['Profile'],1);
    expect(before['Dither'],0);
    expect(before['Brightness'],isNot(13));
    if(viaSettings){
      await tap(find.widgetWithText(TextButton,'Done'));
      expect(find.text('Send photo'),findsOneWidget);
      await tap(find.text('Settings'));
      expect(find.widgetWithText(AppBar,'Settings'),findsOneWidget);
      final saved=find.text('Saved looks');
      if(saved.evaluate().isEmpty){
        await tester.scrollUntilVisible(saved,160,scrollable:find.byType(Scrollable).first);
      }
      await tap(saved);
      expect(find.widgetWithText(AppBar,'Saved looks'),findsOneWidget);
    }else{
      await tap(find.text('Profile'));
      await tap(find.byTooltip('Profile options'));
      final item=find.text('Saved looks');
      if(item.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(item,160,scrollable:find.descendant(
          of:find.byKey(const ValueKey('option-panel-Looks')),matching:find.byType(Scrollable)).first);
      }
      await tap(item);
    }
    await tap(find.text('Warm proof'));
    expect(tester.takeException(),isNull);
    expect(last['Brightness'],13);
    expect(last['Dither'],0,reason:'A colour-only finish ID is not a valid Manga finish');
    expect(last['Profile'],1);
    expect(last['fill'],1);
    expect(last['Color'],40);
    await tap(find.text('Dithering'));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
