// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  testWidgets('Windows Phase 4 comparison opens without changing the shared recipe',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Map? lastRecipe;
    int renders=0,snapshots=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'claimLaunchAnimation':return false;
        case 'projects':case 'list':return [];
        case 'pick':case 'saveProject':return true;
        case 'source':return [77,800,1000,1,Uint8List.fromList(png)];
        case 'draft':return {'texture':300};
        case 'render':
          renders++;
          lastRecipe=Map.of(call.arguments as Map);
          return {'texture':1200,'thumb':png};
        case 'snapshot':snapshots++;return png;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));
    await tester.pumpAndSettle();
    final before=Map.of(lastRecipe!);
    final count=renders;
    await tester.tap(find.text('View').first);
    await tester.pumpAndSettle();
    final compare=find.text('Compare original and rendered');
    expect(compare,findsOneWidget);
    await tester.tap(compare);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('compare-axis')),findsOneWidget);
    expect(snapshots,greaterThan(0));
    await tester.tap(find.byKey(const ValueKey('compare-axis')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.swap_vert),findsOneWidget);
    expect(lastRecipe,before);
    expect(renders,count);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('windows-editor-workspace')),findsOneWidget);
    expect(lastRecipe,before);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
