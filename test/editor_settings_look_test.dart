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
  testWidgets('Settings applies a partial saved look without changing unspecified colour or framing',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Map last={};
    final renders=<Map>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {
          'Profile':['Default','Anime','Cel Shade','Skipper Balanced'],'Color':[
            'Off',...List<String>.filled(39,''),'Skipper'],'defaultColor':40,'languageCode':'en',
          'Dither':['Profile default','Skipper Balanced'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[1],
          'projectTags':'{}',
        };
        case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':jsonEncode({
          'Warm proof':{'Brightness':13,'fill':0,'Border':50},
        })};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [11,800,1000,1];
        case 'render':last=Map.of(call.arguments as Map);renders.add(last);return {'texture':33,'thumb':png};
        case 'draft':return {'texture':22};
        case 'snapshot':return png;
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
    expect(before['Brightness'],isNot(13));
    await tap(find.widgetWithText(TextButton,'Done'));
    expect(find.text('Send photo'),findsOneWidget);
    Future<void> applyLook()async{
      await tap(find.text('Settings'));
      expect(find.widgetWithText(AppBar,'Settings'),findsOneWidget);
      final saved=find.text('Saved looks');
      if(saved.evaluate().isEmpty){
        await tester.scrollUntilVisible(saved,160,scrollable:find.byType(Scrollable).first);
      }
      await tap(saved);
      expect(find.widgetWithText(AppBar,'Saved looks'),findsOneWidget);
      await tap(find.text('Warm proof'));
    }
    await applyLook();
    expect(tester.takeException(),isNull);
    expect(last['Brightness'],13);
    for(final e in before.entries){
      if(e.key!='Brightness'&&!(e.key as String).startsWith('mix'))expect(last[e.key],e.value,reason:'Preserve ${e.key}');
    }
    expect(find.widgetWithText(TextButton,'Done'),findsOneWidget);
    await tap(find.byTooltip('Undo'));
    expect(last,before);
    await tap(find.byTooltip('Redo'));
    expect(last['Brightness'],13);
    // Applying an already matching recipe must also return to the editor.
    await tap(find.widgetWithText(TextButton,'Done'));
    final count=renders.length;
    await applyLook();
    expect(tester.takeException(),isNull);
    expect(find.widgetWithText(TextButton,'Done'),findsOneWidget);
    expect(last['Brightness'],13);
    expect(renders.length,count,reason:'Matching look needs no new render');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
