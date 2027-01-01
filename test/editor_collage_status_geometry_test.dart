// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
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
    (false,'en',const Size(390,844),2.0),
    (true,'ar',const Size(360,780),2.0),
    (false,'nb',const Size(320,640),2.0),
    (false,'en',const Size(390,844),1.0),
    (true,'ar',const Size(640,360),2.0),
    (true,'en',const Size(1100,760),1.0),
    (true,'ar',const Size(1400,800),2.0),
    (false,'en',const Size(1100,760),1.0),
  ])testWidgets('Collage board stays fixed through Shuffle and preparing status ($desktop,$code,$size,$scale)',(tester)async{
    debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng(),cropGate=Completer<Uint8List>();
    int keeps=0,crops=0,designs=0,renders=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':code};
        case 'settings':return {'presets':'{}','hardware':'skipper','languageCode':code,'appearance':scale>1?'Light':'Dark'};
        case 'projects':case 'list':return [];
        case 'photos':return [for(int id=1;id<=3;id++){'id':id,'w':1200,'h':1600,'png':png}];
        case 'collageKeep':keeps++;return true;
        case 'collageCrop':crops++;return crops==1?cropGate.future:png;
        case 'design':designs++;return true;
        case 'source':return [77,1200,1600,1];
        case 'draft':return {'texture':22};
        case 'render':renders++;return {'texture':33,'thumb':png};
        case 'saveProject':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.runAsync(()async{app.main();});await tester.pump();
    Future<void> waitFor(bool Function() condition)async{
      for(int i=0;i<180&&!condition();i++){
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
    else{await tap(find.byType(PopupMenuButton<String>));await tester.tap(find.text(app.tr('Replace all photos')));}
    await tester.pump();await waitFor(()=>keeps>0&&find.text(app.tr('Open in editor')).evaluate().isNotEmpty);
    tester.view.physicalSize=size;tester.platformDispatcher.textScaleFactorTestValue=scale;await tester.pumpAndSettle();
    final board=find.byKey(const Key('collage-board'));
    final open=find.text(app.tr('Open in editor'));
    final action=find.ancestor(of:open,matching:find.byWidgetPredicate((w)=>w is FilledButton)).first;
    Finder rail()=>find.descendant(of:desktop&&size.width>=1000?
      find.byType(GridView):find.byType(ListView).last,matching:find.byType(Scrollable));
    Future<void> chooseLayout(String label,{required bool forward})async{
      final tile=find.text(label);
      if(tile.evaluate().isEmpty)await tester.scrollUntilVisible(tile,(forward?1:-1)*150.0,scrollable:rail());
      await tap(tile);
    }
    await chooseLayout('Grid',forward:false);
    final initial=tester.getRect(board),initialAction=tester.getRect(action);
    expect(initial.shortestSide,greaterThan(100));
    final desktopPanel=find.byKey(const ValueKey('windows-collage-tool-panel'));
    if(desktop&&size.width>=1000){
      expect(desktopPanel,findsOneWidget);
      final panel=tester.getRect(desktopPanel);
      expect(panel.width,closeTo(scale==1?360:640,1));
      expect(initial.width/initial.height,closeTo(.75,.001));
      if(scale==1)expect(initial.width,greaterThan((size.width-36)*.4),
        reason:'Desktop artwork can use more than the old 40% allocation');
      expect(initial.overlaps(panel),isFalse);
      expect(action.hitTestable(),findsOneWidget);
    }else{
      expect(desktopPanel,findsNothing,reason:'Android and small Windows layouts retain their original split');
    }
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_COLLAGE_STATUS_CAPTURE'];
      if(dir==null||code=='nb')return;
      await tester.runAsync(()async{
        final image=await (tester.binding.renderViews.first.debugLayer! as OffsetLayer).toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${desktop?'windows':'android'}-$code-${size.width.toInt()}-${scale.toInt()}-$phase.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    await capture('grid');
    await chooseLayout('Scatter',forward:true);await capture('scatter');
    final scatter=tester.getRect(board),scatterAction=tester.getRect(action);
    print('COLLAGE STATUS $desktop $code $size $scale grid=$initial scatter=$scatter');
    expect(scatter,initial,reason:'Showing Shuffle must not move or resize the collage');
    expect(scatterAction,initialAction);
    final shuffle=find.byTooltip(app.tr('Shuffle'));
    await tap(shuffle);
    expect(tester.getRect(board),initial);
    await chooseLayout('Grid',forward:false);expect(tester.getRect(board),initial);
    await chooseLayout('Scatter',forward:true);
    await tester.tap(open);await tester.pump();await waitFor(()=>crops==1);
    final preparing=tester.getRect(board);await capture('preparing');
    print('COLLAGE STATUS $desktop $code preparing=$preparing');
    expect(preparing,initial,reason:'A changing native preparation caption must not resize the board');
    expect(tester.getRect(action),initialAction);
    expect(tester.widget<FilledButton>(action).onPressed,isNull);
    final status=find.text(app.trFormat('Preparing photo {current} of {total}',{'current':1,'total':3}));
    expect(status,findsOneWidget);
    // A compact caption can scroll on its own even while editing is locked.
    final scroll=find.ancestor(of:status,matching:find.byType(SingleChildScrollView));
    if(scroll.evaluate().isNotEmpty){
      final viewport=tester.getRect(scroll.first),message=tester.getRect(status);
      if(message.bottom>viewport.bottom+.1){
        await tester.dragFrom(viewport.center,const Offset(0,-200));await tester.pumpAndSettle();
        expect(tester.getRect(status).bottom,lessThanOrEqualTo(viewport.bottom+.1));
      }
    }
    cropGate.complete(png);
    await waitFor(()=>designs==1&&renders>0&&find.byType(app.LayoutEditor).evaluate().isEmpty);
    if(desktop&&size.width<370&&scale*16>22){
      expect(find.byTooltip('${app.tr('Done')} (Ctrl+Enter)'),findsOneWidget);
    }else{
      expect(find.text(app.tr('Done')).evaluate().isNotEmpty||find.byTooltip(app.tr('Done')).evaluate().isNotEmpty,isTrue);
    }
    expect(crops,3);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
