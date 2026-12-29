// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

// A tiny compressed fixture with the real proof raster dimensions.
Uint8List fullFrame(){
  final bytes=BytesBuilder()..add([137,80,78,71,13,10,26,10]);
  Uint8List word(int n)=>(ByteData(4)..setUint32(0,n)).buffer.asUint8List();
  void chunk(String type,List<int> data){
    final payload=[...type.codeUnits,...data];
    int crc=0xffffffff;
    for(final b in payload){
      crc^=b;
      for(int i=0;i<8;i++)crc=(crc>>>1)^((crc&1)==1?0xedb88320:0);
    }
    bytes..add(word(data.length))..add(payload)..add(word(crc^0xffffffff));
  }
  chunk('IHDR',[...word(1200),...word(1600),8,0,0,0,0]);
  chunk('IDAT',ZLibEncoder().convert(Uint8List(1201*1600)));
  chunk('IEND',[]);
  return bytes.takeBytes();
}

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
    final png=onePixelPng(),frame=fullFrame();
    Map? lastRecipe;
    int renders=0,snapshots=0,crops=0;
    bool badCrop=false;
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
        case 'snapshot':snapshots++;return frame;
        case 'desktopOriginalCrop':crops++;return badCrop?png:frame;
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
    final originalImage=find.byKey(const ValueKey('compare-original-image'));
    final renderedImage=find.byKey(const ValueKey('compare-rendered-image'));
    final originalPane=find.byKey(const ValueKey('compare-original-pane'));
    final renderedPane=find.byKey(const ValueKey('compare-rendered-pane'));
    expect(originalImage,findsOneWidget);
    expect(renderedImage,findsOneWidget);
    expect(crops,1);
    expect(snapshots,greaterThan(0));
    expect(tester.getRect(originalImage).size,tester.getRect(renderedImage).size);
    expect(tester.getRect(originalPane).right,lessThan(tester.getRect(renderedPane).left));

    await tester.tap(find.byKey(const ValueKey('compare-100')));
    await tester.pumpAndSettle();
    expect(tester.getSize(originalImage),const Size(1200,1600));
    expect(tester.getSize(renderedImage),const Size(1200,1600));
    Offset relative(Finder image,Finder pane)=>tester.getTopLeft(image)-tester.getTopLeft(pane);
    final initial=relative(originalImage,originalPane);
    await tester.drag(originalPane,const Offset(80,50));
    await tester.pumpAndSettle();
    expect(relative(originalImage,originalPane),isNot(initial));
    expect(relative(originalImage,originalPane).dx,closeTo(relative(renderedImage,renderedPane).dx,.01));
    expect(relative(originalImage,originalPane).dy,closeTo(relative(renderedImage,renderedPane).dy,.01));

    Future<void> layout(String name)async{
      await tester.tap(find.byKey(const ValueKey('compare-mode')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }
    await layout('Stacked');
    expect(tester.getRect(originalPane).bottom,lessThan(tester.getRect(renderedPane).top));
    await layout('Split top / bottom');
    expect(find.byIcon(Icons.swap_vert),findsOneWidget);
    expect(tester.getRect(originalImage),tester.getRect(renderedImage));
    await layout('Split left / right');
    expect(find.byIcon(Icons.swap_horiz),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('compare-zoom')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('400%').last);
    await tester.pumpAndSettle();
    expect(tester.getSize(originalImage),const Size(4800,6400));
    await tester.tap(find.byKey(const ValueKey('compare-fit')));
    await tester.pumpAndSettle();
    expect(tester.getSize(originalImage).width,lessThan(1200));
    expect(lastRecipe,before);
    expect(renders,count);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('windows-editor-workspace')),findsOneWidget);
    expect(lastRecipe,before);

    // An unframed / wrong-sized response must never open a misleading proof.
    badCrop=true;
    await tester.tap(find.text('View').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare original and rendered'));
    await tester.pumpAndSettle();
    expect(crops,2);
    expect(originalImage,findsNothing);
    expect(find.byKey(const ValueKey('windows-editor-workspace')),findsOneWidget);
    expect(lastRecipe,before);
    expect(renders,count);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}

