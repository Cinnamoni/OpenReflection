// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (size,scale,code,mode,reduced,power,contrast) in [
    (const Size(390,844),1.0,'en','Full',false,false,false),
    (const Size(640,360),2.0,'ar','Full',false,true,false),
    (const Size(320,640),2.0,'en','Full',true,false,false),
    (const Size(390,844),1.0,'en','Minimal',false,false,false),
    (const Size(390,844),1.0,'en','Off',false,false,false),
    (const Size(390,844),1.0,'en','Full',false,false,true),
    (const Size(390,844),1.0,'en',null,false,true,false),
  ])testWidgets('Collage tab changes reveal only the active controls ($size,mode=$mode,reduced=$reduced,power=$power,contrast=$contrast)',(tester)async{
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng();
    int keeps=0,crops=0,designs=0,renders=0;
    int? sharedCount=3;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':code};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':scale>1?'Light':'Dark',
          if(mode!=null)'animationMode':mode,if(power)'renderBudget':'Power saving','highContrast':contrast};
        case 'projects':return [];
        case 'sharedImportCount':return sharedCount;
        case 'importSharedCollage':return [for(int i=1;i<=3;i++){'id':i,'w':2200,'h':800,'png':png}];
        case 'finishSharedImport':sharedCount=null;return null;
        case 'collageKeep':keeps++;return true;
        case 'collageCrop':crops++;return png;
        case 'design':designs++;return true;
        case 'source':return [77,1200,1600,1];
        case 'draft':return {'texture':22};
        case 'render':renders++;return {'texture':33,'thumb':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.runAsync(()async{app.main();});await tester.pump();
    for(int i=0;i<150&&keeps==0;i++){
      await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:15)));
      await tester.pump(const Duration(milliseconds:16));
    }
    expect(keeps,1);
    await tester.pumpAndSettle();
    tester.view.physicalSize=size;
    tester.platformDispatcher.textScaleFactorTestValue=scale;
    await tester.pumpAndSettle();
    final board=find.byKey(const Key('collage-board'));
    final open=find.text(app.tr('Open in editor'));
    final reveal=find.byKey(const ValueKey('collage-options-reveal'));
    final initial=tester.getRect(board),actionRect=tester.getRect(open);
    final animate=mode=='Full'&&!reduced&&!contrast;
    double opacity()=>tester.widget<Opacity>(reveal).opacity;
    Future<int> boardHash()async=>(await tester.runAsync(()async{
      final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final image=await layer.toImage(tester.getRect(board));
      try{
        final data=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
        int hash=17;for(final byte in data)hash=(31*hash+byte)&0x7fffffff;return hash;
      }finally{image.dispose();}
    }))!;
    Future<void> capture(String stage)async{
      final dir=Platform.environment['OPENREFLECTION_COLLAGE_CAPTURE'];
      if(dir==null||!animate)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&size);
        try{await File('$dir/${scale>1?'wide':'portrait'}-$stage.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Future<void> tapTab(String name)async{
      final tab=find.text(app.tr(name));
      await tester.ensureVisible(tab);await tester.pump();
      expect(tab.hitTestable(),findsOneWidget);
      await tester.tap(tab);await tester.pump();
      expect(find.ancestor(of:tab,matching:find.byType(Semantics)).evaluate().any((e)=>
        (e.widget as Semantics).properties.selected==true),isTrue);
    }
    void stable(){
      expect(tester.getRect(board),initial);expect(tester.getRect(open),actionRect);
      expect(open.hitTestable(),findsOneWidget);
    }
    final hash=await boardHash(),prior=keeps;
    expect(opacity(),1);
    await capture('layout');
    await tapTab('Photo');
    expect(find.byTooltip(app.tr('Next position')),findsOneWidget);
    expect(find.text('Grid'),findsNothing,reason:'Do not cross-fade obsolete Layout controls');
    expect(opacity(),animate?closeTo(.72,.001):1);
    stable();expect(await boardHash(),hash);
    await capture('photo-initial');
    await tester.pump(const Duration(milliseconds:45));
    if(animate)expect(opacity(),inExclusiveRange(.72,1));else expect(opacity(),1);
    stable();
    await capture('photo-mid');
    await tester.pumpAndSettle();expect(opacity(),1);
    expect(await boardHash(),hash);
    // Changing the selected tool property without switching tabs should
    // not replay the fade, and must leave the composition alone.
    await tapTab('Spacing');
    expect(find.text('Margin'),findsOneWidget);
    expect(find.byTooltip(app.tr('Next position')),findsNothing);
    await tester.pumpAndSettle();expect(opacity(),1);
    final corners=find.text('Corners');
    await tester.ensureVisible(corners);await tester.pumpAndSettle();
    await tester.tap(corners);await tester.pump();
    expect(opacity(),1);expect(tester.widget<Slider>(find.byType(Slider)).max,80);
    stable();expect(await boardHash(),hash);
    // A rapid tab retarget never paints two panels or delays its controls.
    await tapTab('Paper');
    expect(find.text('Porcelain'),findsOneWidget);
    await tester.pump(const Duration(milliseconds:35));
    await tapTab('Layout');
    expect(find.text('Grid'),findsOneWidget);
    expect(find.text('Porcelain'),findsNothing);
    expect(opacity(),animate?closeTo(.72,.001):1);
    await tester.pumpAndSettle();expect(opacity(),1);
    stable();expect(await boardHash(),hash);
    expect(keeps,prior);expect(crops,0);expect(designs,0);expect(renders,0);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
