// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_proof_analysis.dart';
import 'support/image_fixture.dart';

Uint8List raster(int width,int height,int Function(int,int) value){
  final out=Uint8List(width*height*4);
  for(int y=0;y<height;y++)for(int x=0;x<width;x++){
    final at=(y*width+x)*4,gray=value(x,y);
    out[at]=gray;out[at+1]=gray;out[at+2]=gray;out[at+3]=255;
  }
  return out;
}
Future<Uint8List> proofPng(Color color)async{
  final recorder=ui.PictureRecorder();
  Canvas(recorder).drawColor(color,BlendMode.src);
  final picture=recorder.endRecording();
  final image=await picture.toImage(1200,1600);
  try{return (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();}
  finally{image.dispose();picture.dispose();}
}
Map<String,Object> timing({bool cached=false,int processing=1000})=>{
  'width':1200,'cached':cached,'prepared':cached,
  'resize':cached?'cached':'10 ms','processing':processing,'display':25,
};

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('known exact RGB, linear luma and block contrast quality measurements',(){
    final black=raster(2,2,(_,__)=>0),white=raster(2,2,(_,__)=>255);
    final extremes=DesktopProofQuality.compare(black,white,2,2);
    expect(extremes.rgbMaePercent,closeTo(100,1e-9));
    expect(extremes.lumaMaePercent,closeTo(100,1e-9));
    expect(extremes.blockLumaMaePercent,closeTo(100,1e-9));
    expect(extremes.blockContrastPercent,isNull);
    final split=raster(16,8,(x,_)=>x<8?0:255);
    final same=DesktopProofQuality.compare(split,split,16,8);
    expect(same.rgbMaePercent,0);expect(same.lumaMaePercent,0);
    expect(same.blockLumaMaePercent,0);expect(same.blockContrastPercent,100);
    final gray=raster(16,8,(_,__)=>128);
    final flat=DesktopProofQuality.compare(split,gray,16,8);
    expect(flat.blockLumaMaePercent,closeTo(50,1e-9));expect(flat.blockContrastPercent,closeTo(0,1e-6));
    final inverse=raster(16,8,(x,_)=>x<8?255:0);
    final swapped=DesktopProofQuality.compare(split,inverse,16,8);
    expect(swapped.blockLumaMaePercent,closeTo(100,1e-9));expect(swapped.blockContrastPercent,100);
    expect(()=>DesktopProofQuality.compare(black,white,1,2),throwsArgumentError);
  });
  test('measured native throughput only for real computed full renders',(){
    final raw=timing();
    final sample=DesktopRenderTiming.fromResult(raw,1200000,displayOnly:false)!;
    expect(sample.requestMs,1200);expect(sample.processingMs,1000);expect(sample.outputMs,25);
    expect(sample.resizeMs,10);expect(sample.megapixelsPerSecond,1.92);
    expect(DesktopRenderTiming.fromResult(timing(cached:true),1200000,displayOnly:false)!.megapixelsPerSecond,isNull);
    expect(DesktopRenderTiming.fromResult(timing(),1200000,displayOnly:true)!.megapixelsPerSecond,isNull);
    expect(DesktopRenderTiming.fromResult(timing(processing:0),1200000,displayOnly:false)!.megapixelsPerSecond,isNull);
    expect(DesktopRenderTiming.fromResult({...raw,'width':600},1000,displayOnly:false),isNull);
    expect(DesktopRenderTiming.fromResult({...raw,'processing':-1},1000,displayOnly:false),isNull);
    expect(DesktopRenderTiming.fromResult({'width':1200},1000,displayOnly:false),isNull);
  });
  for(final language in ['en','ar'])
  testWidgets('Windows approved comparison statistics preserve identity and align readouts ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,900);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final source=(await tester.runAsync(()=>proofPng(Colors.black)))!;
    final rendered=(await tester.runAsync(()=>proofPng(Colors.white)))!;
    final thumb=onePixelPng();
    int renders=0,drafts=0,refreshes=0,picks=0;
    bool hasTiming=true;
    Map? lastRecipe;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'claimLaunchAnimation':return false;
        case 'projects':case 'list':return [];
        case 'pick':picks++;return true;
        case 'saveProject':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':return Uint8List.fromList(rendered);
        case 'desktopOriginalCrop':return source;
        case 'draft':drafts++;return {'texture':300,'width':300,'processing':99999};
        case 'render':renders++;lastRecipe=Map.of(call.arguments as Map);
          return {'bytes':Uint8List.fromList(rendered),'thumb':thumb,if(hasTiming)...timing()};
        case 'refreshProof':refreshes++;
          return {'bytes':Uint8List.fromList(rendered),'thumb':thumb,...timing(cached:true,processing:0)};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    addTearDown(()=>app.selectAppLanguage('en'));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));
    await tester.pumpAndSettle();
    Future<void> ctrl(LogicalKeyboardKey key)async{
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(key);await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }
    String read(String key)=>tester.widget<Text>(find.byKey(ValueKey(key))).data!;
    Future<void> openStats()async{
      final count=renders,recipe=Map.of(lastRecipe!),draftCount=drafts;
      await ctrl(LogicalKeyboardKey.keyK);
      await tester.enterText(find.descendant(of:find.byType(app.DesktopCommandPalette),matching:find.byType(TextField)),app.tr('Compare original and rendered'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile,app.tr('Compare original and rendered')));await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('compare-100')));await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('compare-analysis-toggle')));await tester.pump();
      final section=find.byKey(const ValueKey('compare-statistics-section'));
      final label=find.descendant(of:section,matching:find.text(app.tr('Render statistics')));
      await tester.ensureVisible(label);await tester.pump();await tester.tap(label);await tester.pump();
      final metric=find.byKey(const ValueKey('compare-stat-rgb'));
      for(int n=0;n<160&&metric.evaluate().isEmpty;n++){
        await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:20)));
        await tester.pump();
      }
      expect(metric,findsOneWidget);
      expect(read('compare-stat-rgb'),'100.00%');expect(read('compare-stat-luma'),'100.00%');
      expect(read('compare-stat-block-error'),'100.00%');expect(read('compare-stat-contrast'),app.tr('Unavailable'));
      expect(tester.getSize(find.byKey(const ValueKey('compare-rendered-image'))),const Size(1200,1600));
      expect(renders,count);expect(drafts,draftCount);expect(lastRecipe,recipe);
    }
    Future<void> closeStats()async{
      await tester.tap(find.byType(BackButton));await tester.pumpAndSettle();
    }
    await openStats();
    expect(read('compare-stat-provenance'),app.tr('Full render request'));
    expect(read('compare-stat-processing'),'1000 ms');
    expect(read('compare-stat-throughput'),'1.92 MP/s');
    final count=renders,recipe=Map.of(lastRecipe!),draftCount=drafts;
    final qualityKeys=['compare-stat-rgb','compare-stat-luma','compare-stat-block-error','compare-stat-contrast'];
    final timingKeys=['compare-stat-request','compare-stat-resize','compare-stat-processing','compare-stat-output','compare-stat-throughput'];
    Finder field(String key)=>find.byKey(ValueKey(key));
    double end(Rect rect)=>language=='ar'?rect.left:rect.right;
    for(final group in [qualityKeys,timingKeys]){
      final anchor=end(tester.getRect(field(group.first)));
      for(final key in group){
        final label=tester.getRect(field('$key-label')),value=tester.getRect(field(key));
        expect(end(value),closeTo(anchor,0.01));
        expect(language=='ar'?label.left-value.right:value.left-label.right,greaterThanOrEqualTo(8));
      }
    }
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    for(final key in [...qualityKeys,...timingKeys]){
      final label=tester.getRect(field('$key-label')),value=tester.getRect(field(key));
      expect(value.top-label.bottom,greaterThanOrEqualTo(4));
      expect(value.left,label.left);expect(value.right,label.right);
    }
    expect(read('compare-stat-throughput'),'1.92 MP/s');
    expect(tester.widget<Text>(field('compare-stat-throughput')).textDirection,TextDirection.ltr);
    expect(tester.widget<Text>(field('compare-stat-contrast')).textDirection,language=='ar'?TextDirection.rtl:TextDirection.ltr);
    await tester.ensureVisible(field('compare-stat-throughput'));await tester.pumpAndSettle();
    expect(field('compare-stat-throughput').hitTestable(),findsOneWidget);
    // Numeric axes keep their physical direction at both text sizes while
    // the caption follows the active language. Sample readouts are not
    // mirrored, and toggling histogram views never requests a new proof.
    Future<void> checkAxis()async{
      final histogram=field('compare-histogram'),axis=field('compare-histogram-axis');
      final min=field('compare-histogram-min'),max=field('compare-histogram-max');
      final caption=field('compare-histogram-caption');
      await tester.ensureVisible(axis);await tester.pumpAndSettle();
      final plot=tester.getRect(histogram);
      expect(tester.getRect(min).left,closeTo(plot.left,1));
      expect(tester.getRect(max).right,closeTo(plot.right,1));
      expect(tester.getRect(min).right,lessThan(tester.getRect(caption).left));
      expect(tester.getRect(caption).right,lessThan(tester.getRect(max).left));
      expect(tester.widget<Text>(caption).textDirection,
        language=='ar'?TextDirection.rtl:TextDirection.ltr);
      expect(read('compare-histogram-min'),'0');
      expect(read('compare-histogram-max'),'255');
    }
    await checkAxis();
    final luminance=find.widgetWithText(ChoiceChip,app.tr('Luminance'));
    await tester.ensureVisible(luminance);await tester.pumpAndSettle();
    await tester.tap(luminance);await tester.pumpAndSettle();
    expect(read('compare-histogram-caption'),app.tr('Linear Y · log counts'));
    await checkAxis();
    final pane=field('compare-original-pane');
    await tester.tapAt(tester.getCenter(pane));await tester.pumpAndSettle();
    final coordinate=field('compare-sample-coordinate');
    await tester.ensureVisible(coordinate);await tester.pumpAndSettle();
    expect(tester.widget<Text>(coordinate).textDirection,TextDirection.ltr);
    final sample=find.byWidgetPredicate((w)=>w is SelectableText&&w.data=='RGB 0, 0, 0');
    expect(sample,findsOneWidget);
    expect(tester.widget<SelectableText>(sample).textDirection,TextDirection.ltr);
    tester.platformDispatcher.textScaleFactorTestValue=1;await tester.pumpAndSettle();
    await checkAxis();
    expect(renders,count);expect(drafts,draftCount);expect(lastRecipe,recipe);expect(tester.takeException(),isNull);
    tester.platformDispatcher.textScaleFactorTestValue=1;await tester.pumpAndSettle();
    await closeStats();
    // Same proof can reopen without requesting a new renderer calculation.
    await openStats();expect(read('compare-stat-processing'),'1000 ms');await closeStats();
    final paper=find.byKey(const ValueKey('drawer-paper-preview'));
    await tester.ensureVisible(paper);await tester.pump();await tester.tap(paper);await tester.pumpAndSettle();
    expect(refreshes,1);
    await openStats();
    expect(read('compare-stat-provenance'),app.tr('Display-only refresh'));
    expect(read('compare-stat-processing'),'0 ms');expect(read('compare-stat-throughput'),app.tr('Unavailable'));
    await closeStats();
    // A different accepted project/PNG with no timing must never inherit
    // the earlier full-render or display-only timing.
    hasTiming=false;
    await ctrl(LogicalKeyboardKey.keyO);
    expect(picks,2);
    await openStats();
    expect(find.byKey(const ValueKey('compare-stat-timing-unavailable')),findsOneWidget);
    expect(find.byKey(const ValueKey('compare-stat-provenance')),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
