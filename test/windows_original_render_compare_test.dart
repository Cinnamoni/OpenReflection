// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';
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
    addTearDown(()=>app.selectAppLanguage('en'));
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize=const Size(1280,800);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),frame=fullFrame();
    Map? lastRecipe;
    int renders=0,snapshots=0,crops=0,pigments=0;
    bool badCrop=false;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final detached=<Map>[];
    messenger.setMockMethodCallHandler(WindowsPreviewWindow.channel,(call)async{
      if(call.method=='closeLive')return true;
      detached.add(Map.of(call.arguments as Map));
      return {'opened':true,'onOtherDisplay':true,'displayCount':2};
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsPreviewWindow.channel,null));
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
        case 'desktopPigmentCounts':pigments++;return [1920000,0,0,0,0,0];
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
    expect(pigments,1);
    expect(snapshots,greaterThan(0));
    expect(tester.getRect(originalImage).size,tester.getRect(renderedImage).size);
    expect(tester.getRect(originalPane).top,closeTo(tester.getRect(renderedPane).top,1));
    expect(tester.getRect(originalPane).right,lessThan(tester.getRect(renderedPane).left));
    final focusCanvas=find.byKey(const ValueKey('compare-focus'));
    final beforeFocus=tester.getRect(originalImage);
    await tester.ensureVisible(focusCanvas);
    await tester.tap(focusCanvas);await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(focusCanvas).isSelected,isTrue);
    expect(tester.getRect(originalImage),beforeFocus);
    expect(tester.getRect(renderedImage).size,beforeFocus.size);
    final surround=tester.widget<ColoredBox>(find.byKey(const ValueKey('compare-source-surround')));
    expect(surround.color.red,surround.color.green);
    expect(surround.color.green,surround.color.blue);
    await tester.tap(focusCanvas);await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('compare-mode')));
    await tester.pumpAndSettle();
    expect(tester.getRect(originalImage),beforeFocus);
    final toolbar=find.byKey(const ValueKey('compare-toolbar'));
    final modeControl=find.byKey(const ValueKey('compare-mode'));
    expect(tester.getRect(modeControl).left-tester.getRect(toolbar).left,closeTo(10,1));

    await tester.tap(find.byKey(const ValueKey('compare-detach')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Detach comparison to another display'));
    await tester.pumpAndSettle();
    expect(detached.single,{'original':frame,'rendered':frame,'anotherDisplay':true});
    expect(find.byKey(const ValueKey('compare-original-image')),findsOneWidget);
    expect(renders,count);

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

    await tester.tap(find.byKey(const ValueKey('compare-navigator-toggle')));
    await tester.pumpAndSettle();
    final navigator=find.byKey(const ValueKey('compare-navigator'));
    expect(navigator,findsOneWidget);
    final semantics=tester.ensureSemantics();
    try{
    final navSemantic=find.bySemanticsLabel('Navigator thumbnail. Select a region to pan both previews.');
    expect(navSemantic,findsOneWidget);
    await tester.tapAt(tester.getCenter(navigator));
    await tester.pumpAndSettle();
    final beforeSemanticPan=relative(originalImage,originalPane);
    final navNode=tester.getSemantics(navSemantic);
    expect(navNode.getSemanticsData().value,'50%, 50%');
    expect(navNode.getSemanticsData().hasAction(ui.SemanticsAction.scrollRight),isTrue);
    expect(navNode.getSemanticsData().hasAction(ui.SemanticsAction.scrollDown),isTrue);
    tester.binding.pipelineOwner.semanticsOwner!.performAction(navNode.id,ui.SemanticsAction.scrollRight);
    await tester.pumpAndSettle();
    expect(relative(originalImage,originalPane).dx,lessThan(beforeSemanticPan.dx));
    expect(relative(originalImage,originalPane).dx,closeTo(relative(renderedImage,renderedPane).dx,.01));
    final beforeY=relative(originalImage,originalPane).dy;
    tester.binding.pipelineOwner.semanticsOwner!.performAction(tester.getSemantics(navSemantic).id,ui.SemanticsAction.scrollDown);
    await tester.pumpAndSettle();
    expect(relative(originalImage,originalPane).dy,lessThan(beforeY));
    expect(relative(originalImage,originalPane).dy,closeTo(relative(renderedImage,renderedPane).dy,.01));
    expect(tester.getSemantics(navSemantic).getSemanticsData().value,'60%, 60%');
    Focus.of(tester.element(navigator)).requestFocus();
    await tester.pump();
    final beforeKey=relative(originalImage,originalPane);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(relative(originalImage,originalPane).dx,greaterThan(beforeKey.dx));
    expect(tester.getSemantics(navSemantic).getSemanticsData().value,'50%, 60%');
    final beforeNavigator=relative(originalImage,originalPane);
    await tester.tapAt(tester.getBottomRight(navigator)-const Offset(5,5));
    await tester.pumpAndSettle();
    expect(relative(originalImage,originalPane),isNot(beforeNavigator));
    expect(relative(originalImage,originalPane).dx,closeTo(relative(renderedImage,renderedPane).dx,.01));
    expect(relative(originalImage,originalPane).dy,closeTo(relative(renderedImage,renderedPane).dy,.01));
    await tester.tap(find.byKey(const ValueKey('compare-navigator-toggle')));
    await tester.pumpAndSettle();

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
    final split=find.bySemanticsLabel('Split view');
    expect(split,findsOneWidget);
    final splitNode=tester.getSemantics(split);
    expect(splitNode.getSemanticsData().hasFlag(ui.SemanticsFlag.isSlider),isTrue);
    expect(splitNode.getSemanticsData().value,'50%');
    expect(splitNode.getSemanticsData().hasAction(ui.SemanticsAction.increase),isTrue);
    tester.binding.pipelineOwner.semanticsOwner!.performAction(splitNode.id,ui.SemanticsAction.increase);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(split).getSemanticsData().value,'55%');
    await layout('Split left / right');
    expect(find.byIcon(Icons.swap_horiz),findsOneWidget);
    expect(tester.getSemantics(split).getSemanticsData().hasAction(ui.SemanticsAction.decrease),isTrue);
    tester.binding.pipelineOwner.semanticsOwner!.performAction(tester.getSemantics(split).id,ui.SemanticsAction.decrease);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(split).getSemanticsData().value,'45%');
    }finally{semantics.dispose();}
    await tester.tap(find.byKey(const ValueKey('compare-zoom')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('400%').last);
    await tester.pumpAndSettle();
    expect(tester.getSize(originalImage),const Size(4800,6400));
    await tester.tap(find.byKey(const ValueKey('compare-fit')));
    await tester.pumpAndSettle();
    expect(tester.getSize(originalImage).width,lessThan(1200));
    // The inspection controls are immediately available even while decoding
    // the proof in the background. Avoid settling a live progress indicator.
    await tester.tap(find.byKey(const ValueKey('compare-analysis-toggle')));
    await tester.pump();
    final inspector=find.byKey(const ValueKey('compare-inspector'));
    expect(inspector,findsOneWidget);
    expect(find.byKey(const ValueKey('compare-pigment-coverage')),findsOneWidget);
    final note=find.text('Displayed sRGB pixels, including borders.');
    expect(tester.widget<Text>(note).style!.fontSize,
      Theme.of(tester.element(note)).textTheme.bodySmall!.fontSize);
    expect(tester.getRect(inspector).left,greaterThan(tester.getRect(originalPane).right));
    final art=tester.getRect(originalImage);
    await tester.tapAt(Offset(art.left+art.width*.25,art.top+art.height*.25));
    await tester.pump(const Duration(milliseconds:400));
    expect(find.byKey(const ValueKey('compare-sample-coordinate')),findsOneWidget);
    // Compact comparison keeps both proofs and the analysis panel reachable
    // at magnified RTL text; the display change never requests a new render.
    app.selectAppLanguage('ar');
    tester.platformDispatcher.textScaleFactorTestValue=2;
    tester.view.physicalSize=const Size(900,760);
    await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(Directionality.of(tester.element(toolbar)),TextDirection.rtl);
    expect(find.byKey(const ValueKey('compare-analysis-toggle')).hitTestable(),findsOneWidget);
    expect(tester.getRect(inspector).top,greaterThanOrEqualTo(tester.getRect(originalPane).bottom));
    expect(tester.getSize(originalImage),tester.getSize(renderedImage));
    expect(tester.getSize(inspector).height,greaterThan(0));
    expect(tester.takeException(),isNull);
    expect(lastRecipe,before);expect(renders,count);
    app.selectAppLanguage('en');
    tester.platformDispatcher.textScaleFactorTestValue=1;
    tester.view.physicalSize=const Size(1280,800);
    await tester.pump();await tester.pump(const Duration(milliseconds:400));
    await tester.tap(find.byKey(const ValueKey('compare-analysis-toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('compare-inspector')),findsNothing);
    expect(lastRecipe,before);
    expect(renders,count);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('windows-editor-workspace')),findsOneWidget);
    expect(lastRecipe,before);

    await tester.tap(find.text('View').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Detach live preview'));
    await tester.pumpAndSettle();
    expect(detached.last['rendered'],frame);
    expect(detached.last['anotherDisplay'],false);
    expect(detached.last['liveToken'],isA<String>());
    expect(detached.length,2);
    expect(renders,count);
    expect(lastRecipe,before);

    // An unframed / wrong-sized response must never open a misleading proof.
    badCrop=true;
    await tester.tap(find.text('View').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare original and rendered'));
    await tester.pumpAndSettle();
    expect(crops,2);
    expect(pigments,1);
    expect(originalImage,findsNothing);
    expect(find.byKey(const ValueKey('windows-editor-workspace')),findsOneWidget);
    expect(lastRecipe,before);
    expect(renders,count);
    // The in-editor A/B split exposes the same accessible adjustment.
    final abSemantics=tester.ensureSemantics();
    try{
      final pinText=find.text('Pin A'),pinTooltip=find.byTooltip('Pin A');
      final pin=pinText.evaluate().isNotEmpty?pinText:pinTooltip;
      expect(pin,findsOneWidget);
      await tester.tap(pin);
      await tester.pumpAndSettle();
      final abSplit=find.bySemanticsLabel('Split view');
      expect(abSplit,findsOneWidget);
      expect(tester.getSemantics(abSplit).getSemanticsData().value,'50%');
      tester.binding.pipelineOwner.semanticsOwner!.performAction(tester.getSemantics(abSplit).id,ui.SemanticsAction.increase);
      await tester.pumpAndSettle();
      expect(tester.getSemantics(abSplit).getSemanticsData().value,'55%');
      expect(lastRecipe,before);
      expect(renders,count);
      await tester.tap(find.text('A/B'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Split view'),findsOneWidget);
      final routeNode=tester.getSemantics(find.bySemanticsLabel('Split view'));
      expect(routeNode.getSemanticsData().hasFlag(ui.SemanticsFlag.isSlider),isTrue);
      final prior=routeNode.getSemanticsData().value;
      tester.binding.pipelineOwner.semanticsOwner!.performAction(routeNode.id,ui.SemanticsAction.decrease);
      await tester.pumpAndSettle();
      expect(tester.getSemantics(find.bySemanticsLabel('Split view')).getSemanticsData().value,isNot(prior));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(lastRecipe,before);
      expect(renders,count);
    }finally{abSemantics.dispose();}
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}

