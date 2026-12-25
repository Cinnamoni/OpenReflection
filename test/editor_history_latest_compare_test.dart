// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final failed in [false,true])
  testWidgets('A newer History comparison supersedes the previous proof (failed=$failed)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final first=Completer<Uint8List?>(),second=Completer<Uint8List?>();
    final recipes=<Map>[];Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
          'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':case 'optionPreview':return png;
        case 'inkProof':recipes.add(Map.of(call.arguments as Map));return recipes.length==1?first.future:second.future;
        case 'render':last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'saveProject':return true;
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{await tester.ensureVisible(f.last);await tester.pumpAndSettle();await tester.tap(f.last);await tester.pumpAndSettle();}
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Fill'));
    await tap(find.text('Adjust'));await tap(find.byTooltip('Brightness +1'));
    expect(last['fill'],1);expect(last['Brightness'],1);
    final before=Map.of(last);
    final compare=find.widgetWithText(AppBar,'Compare');
    Future<void> compareHistory(String stage)async{
      await tap(find.byTooltip('Tools'));await tap(find.text('History'));
      await tap(find.text(stage));await tap(find.text('Compare with current'));
    }
    await compareHistory('1 · Start');
    expect(recipes,hasLength(1));expect(recipes[0]['fill'],0);
    await compareHistory('2 · Frame');
    expect(recipes,hasLength(2));expect(recipes[1]['fill'],1);expect(recipes[1]['Brightness'],0);
    // Both menus have closed, the photo hasn't changed, and both requests
    // are in flight. The older completion must still be stale by intent.
    first.complete(failed?null:png);await tester.pumpAndSettle();
    expect(compare,findsNothing,reason:'Do not show the superseded Start comparison');
    expect(find.text('Preview unavailable'),findsNothing,reason:'Do not report errors from the superseded request');
    expect(last,before);
    second.complete(png);await tester.pumpAndSettle();
    expect(compare,findsOneWidget);
    expect(find.text('2 · Frame'),findsOneWidget);
    await tap(find.text('Use A'));
    expect(compare,findsNothing);expect(last['fill'],1);expect(last['Brightness'],0);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
