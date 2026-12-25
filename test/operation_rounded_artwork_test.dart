// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'motion_frames.dart';

final red=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC');
Future<({Uint8List bytes,int width,int height})> capture(WidgetTester tester,RenderRepaintBoundary boundary)async=>
    (await tester.runAsync(()async{
      final image=await boundary.toImage();
      try{
        return (bytes:Uint8List.fromList((await image.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List()),
          width:image.width,height:image.height);
      }finally{image.dispose();}
    }))!;
bool redPixel(({Uint8List bytes,int width,int height}) shot,int x,int y){
  final i=(y*shot.width+x)*4,b=shot.bytes;
  return b[i]>230&&b[i+1]<25&&b[i+2]<25&&b[i+3]>230;
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final reduced in [false,true])testWidgets('Actual Auto artwork matches the rounded perimeter (reduced: $reduced)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final gate=Completer<List<dynamic>>();
    int held=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Manga','People'],
          'Color':['Off','Skipper','Cel Colour'],'defaultColor':0,'languageCode':'en',
          'Dither':['Profile default','Adaptive','Adaptive ordered','Atkinson'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'hardware':'skipper','presets':'{}'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [-1,800,1000,1];
        case 'render':return {'bytes':red,'thumb':red};
        case 'draft':return {'bytes':red};
        case 'snapshot':return red;
        case 'saveProject':return true;
        case 'smartImage':return [for(final name in ['Contours','Softer tones','Crisper detail'])
          {'title':name,'profile':'Anime','color':'Skipper','Brightness':8}];
        case 'scorePreviewBatch':held++;return gate.future;
        case 'scorePreview':return 65.0;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    final image=find.descendant(of:find.byKey(const ValueKey('auto-preview-pane')),matching:find.byType(Image)).first;
    RenderRepaintBoundary boundary()=>tester.element(image).findAncestorRenderObjectOfType<RenderRepaintBoundary>()!;
    await tester.runAsync(()=>precacheImage(tester.widget<Image>(image).image,tester.element(image)));
    await tester.pumpAndSettle();
    final idle=await capture(tester,boundary());
    debugPrint('Idle boundary ${idle.width}×${idle.height}, first RGBA ${idle.bytes.take(4).toList()}, centre ${idle.bytes.skip((idle.height~/2*idle.width+idle.width~/2)*4).take(4).toList()}');
    expect(redPixel(idle,0,0),isTrue,reason:'Idle editing keeps the exact rectangular crop visible');
    await tester.tap(find.text('Auto'));await tester.pump();
    await pumpMotion(tester,350);
    expect(held,greaterThan(0));expect(find.byType(app.NeonFrame),findsOneWidget);
    final active=await capture(tester,boundary());
    expect(redPixel(active,active.width~/2,active.height~/2),isTrue);
    debugPrint('Auto red corners ${[redPixel(active,0,0),redPixel(active,active.width-1,0),redPixel(active,0,active.height-1),redPixel(active,active.width-1,active.height-1)]}');
    expect(redPixel(active,0,0),isFalse);
    expect(redPixel(active,active.width-1,0),isFalse);
    expect(redPixel(active,0,active.height-1),isFalse);
    expect(redPixel(active,active.width-1,active.height-1),isFalse);
    await tester.tap(find.byTooltip('Cancel Auto'));await tester.pump();
    gate.complete([]);await tester.pumpAndSettle();
    expect(find.byType(app.NeonFrame),findsNothing);
    final cancelled=await capture(tester,boundary());
    expect(redPixel(cancelled,0,0),isTrue);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  for(final reduced in [false,true])testWidgets('Actual Transfer artwork respects the rounded inner frame (reduced: $reduced)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper'};
      return {'busy':true,'accepted':false,'text':'Tap the NFC corner of your frame','percent':-1,'log':''};
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    const root=ValueKey('transfer-capture');
    await tester.pumpWidget(MaterialApp(home:RepaintBoundary(key:root,
      child:app.Review(red,'Review photo',hardware:'skipper'))));
    await tester.pumpAndSettle();
    final art=find.byKey(const ValueKey('transfer-artwork'));
    await tester.runAsync(()=>precacheImage(tester.widget<Image>(art).image,tester.element(art)));
    await tester.pumpAndSettle();
    final rect=tester.getRect(art);
    final provider=tester.widget<Image>(art).image;
    await tester.tap(find.text('Send to Skipper'));await tester.pump();await pumpMotion(tester,350);
    expect(tester.getRect(art),rect);
    expect(tester.widget<Image>(art).image,same(provider));
    final shot=await capture(tester,tester.renderObject<RenderRepaintBoundary>(find.byKey(root)));
    final left=rect.left.ceil(),right=rect.right.floor()-1,top=rect.top.ceil(),bottom=rect.bottom.floor()-1;
    debugPrint('Transfer shot ${shot.width}×${shot.height}, art $rect, centre ${shot.bytes.skip((rect.center.dy.floor()*shot.width+rect.center.dx.floor())*4).take(4).toList()}');
    expect(redPixel(shot,rect.center.dx.floor(),rect.center.dy.floor()),isTrue);
    debugPrint('Transfer red corners ${[redPixel(shot,left,top),redPixel(shot,right,top),redPixel(shot,left,bottom),redPixel(shot,right,bottom)]}');
    expect(redPixel(shot,left,top),isFalse);
    expect(redPixel(shot,right,top),isFalse);
    expect(redPixel(shot,left,bottom),isFalse);
    expect(redPixel(shot,right,bottom),isFalse);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
