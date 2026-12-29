// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (desktop,code,size,scale) in [
    (true,'en',const Size(390,844),2.0),
    (true,'ar',const Size(640,360),2.0),
    (true,'nb',const Size(640,360),1.0),
    (false,'en',const Size(390,844),2.0),
  ])testWidgets('Collage rails follow direct drag without changing the artwork ($desktop,$code,$size,$scale)',(tester)async{
    debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    int keeps=0,crops=0,designs=0;
    final png=onePixelPng();
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':code};
        case 'settings':return {'presets':'{}','hardware':'skipper','languageCode':code,'appearance':scale>1?'Light':'Dark','animationMode':'Full'};
        case 'projects':case 'list':return [];
        case 'photos':return [for(int id=1;id<=3;id++){'id':id,'w':1200,'h':1600,'png':png}];
        case 'collageKeep':keeps++;return true;
        case 'collageCrop':crops++;return png;
        case 'design':designs++;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.runAsync(()async{app.main();});await tester.pump();
    Future<void> waitFor(bool Function() condition)async{
      for(int i=0;i<150&&!condition();i++){
        await tester.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:15));});
        await tester.pump(const Duration(milliseconds:16));
      }
      expect(condition(),isTrue);await tester.pumpAndSettle();
    }
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);await tester.tap(f.last);await tester.pumpAndSettle();
    }
    final home=find.byKey(const ValueKey('home-create-collage'));
    await waitFor(()=>home.hitTestable().evaluate().isNotEmpty);await tap(home);
    final choose=find.text(app.tr('Choose 2–12 photos'));
    if(choose.evaluate().isNotEmpty){await tester.tap(choose);}
    else{
      // The session draft intentionally survives another editor visit.
      await tap(find.byType(PopupMenuButton<String>));
      await tester.tap(find.text(app.tr('Replace all photos')));
    }
    await tester.pump();
    await waitFor(()=>keeps>0&&find.text(app.tr('Open in editor')).evaluate().isNotEmpty);
    tester.view.physicalSize=size;tester.platformDispatcher.textScaleFactorTestValue=scale;await tester.pumpAndSettle();
    final board=find.byKey(const Key('collage-board'));
    expect(tester.getRect(board).shortestSide,greaterThan(100));
    Future<int> pixels()async=>(await tester.runAsync(()async{
      final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final image=await layer.toImage(tester.getRect(board));
      try{
        final data=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
        int hash=19;for(final n in data)hash=(31*hash+n)&0x7fffffff;return hash;
      }finally{image.dispose();}
    }))!;
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_COLLAGE_RAIL_CAPTURE'];
      if(dir==null||!desktop)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/$code-$phase.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Finder railFor(Finder child)=>find.ancestor(of:child,matching:find.byType(Scrollable)).first;
    Finder choicesRail()=>find.descendant(of:find.byType(ListView).last,matching:find.byType(Scrollable)).first;
    Future<void> dragRail(Finder rail,{required bool forward,required ui.PointerDeviceKind kind})async{
      final pos=tester.state<ScrollableState>(rail).position;
      final box=tester.getRect(rail);
      final direction=pos.axisDirection==AxisDirection.left?1.0:-1.0;
      final delta=direction*(forward?1.0:-1.0)*box.width*.75;
      final before=pos.pixels;
      final gesture=await tester.startGesture(box.center,kind:kind);
      for(int i=0;i<4;i++){await gesture.moveBy(Offset(delta/4,0));await tester.pump(const Duration(milliseconds:30));}
      final during=pos.pixels;
      await gesture.up();await tester.pumpAndSettle();
      print('COLLAGE rail $code desktop=$desktop kind=$kind direction=${pos.axisDirection} offset=$before->$during->${pos.pixels}');
      expect((during-before).abs(),greaterThan(5),reason:'The rail follows the pointer before release');
    }
    Future<void> reach(Finder rail,Finder target,{required bool forward})async{
      for(int i=0;i<12&&target.hitTestable().evaluate().isEmpty;i++){
        await dragRail(rail,forward:forward,kind:desktop?ui.PointerDeviceKind.mouse:ui.PointerDeviceKind.touch);
      }
      expect(target.hitTestable(),findsOneWidget);
    }
    await tap(find.text('Grid'));await tap(find.text(app.tr('Paper')));await tap(find.text('Porcelain'));
    await tap(find.text(app.tr('Photo')));
    final slider=find.byType(Slider);
    await tester.tapAt(tester.getCenter(slider));await tester.pumpAndSettle();
    final zoom=tester.widget<Slider>(slider).value;expect(zoom,greaterThan(1));
    await tap(find.text(app.tr('Layout')));
    final initial=tester.getRect(board);
    final layoutRail=choicesRail();
    final initialBoard=await pixels();
    final late=find.text('Film');
    expect(late.hitTestable(),findsNothing);
    await capture('before-layout');
    await reach(layoutRail,late,forward:true);
    expect(await pixels(),initialBoard,reason:'Scrolling previews must not select a layout or alter crops');
    expect(tester.getRect(board),initial);
    await capture('late-layout');
    await tap(late);expect(await pixels(),isNot(initialBoard),reason:'A deliberate tap selects the newly visible layout');
    final newBoard=await pixels();
    final tabRail=railFor(find.text(app.tr('Layout')));
    final paper=find.text(app.tr('Paper'));
    if(paper.hitTestable().evaluate().isEmpty)await reach(tabRail,paper,forward:true);
    await tap(paper);
    final paperRail=choicesRail(),cork=find.text('Cork');
    await tap(find.text('Porcelain'));
    expect(await pixels(),newBoard);
    expect(cork.hitTestable(),findsNothing);
    await reach(paperRail,cork,forward:true);
    expect(await pixels(),newBoard,reason:'Dragging the paper rail must not select a background');
    expect(tester.getRect(board),initial);
    await capture('late-paper');
    await tap(cork);expect(await pixels(),isNot(newBoard));
    final photo=find.text(app.tr('Photo'));
    if(photo.hitTestable().evaluate().isEmpty)await reach(tabRail,photo,forward:false);
    await tap(photo);expect(tester.widget<Slider>(slider).value,zoom);
    expect(tester.getRect(board),initial);expect(crops,0);expect(designs,0);
    final hint=desktop?'Drag to frame · Photo zoom slider':'Drag to frame · Pinch to zoom';
    expect(find.text(app.tr(hint)),findsOneWidget);
    if(desktop&&code!='en')expect(app.tr(hint),isNot(hint));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
