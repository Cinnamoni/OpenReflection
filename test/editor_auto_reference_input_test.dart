// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  for(final (desktop,mode,large) in [(true,'Full',false),(true,'Off',true),(false,'Full',true)])testWidgets('Auto reference responds to keyboard and accessible activation ($desktop,$mode,$large)',(tester)async{
    if(desktop)debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=desktop?const Size(980,680):const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final semantics=tester.ensureSemantics();
    final png=onePixelPng();
    final original=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC');
    bool failReference=true;
    int tileRequests=0,referenceRequests=0,renders=0,scores=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,
          'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
            'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis','Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':mode,'appearance':large?'Light':'Dark'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'snapshot':return png;
        case 'optionPreview':
          if(call.arguments['previewPriority']=='tile'){
            if(call.arguments['originalCrop']==true){
              referenceRequests++;
              if(failReference){failReference=false;return Uint8List(0);}
              return original;
            }
            tileRequests++;
          }
          return png;
        case 'inkProof':return png;
        case 'saveProject':return true;
        case 'render':
          renders++;last=Map.of(call.arguments as Map);
          return {'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
        case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail'])
          {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
        case 'scorePreviewBatch':return null;
        case 'scorePreview':
          final m=call.arguments as Map;
          if(m['autoMetrics']!=true)return 65.0;
          scores++;
          if(m['autoNative']==true)return <num>[0,0,0,0];
          return <num>[m['Profile']==1&&m['Brightness']==8?98:60,.5,100];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(String text)async{
      final f=find.text(text);
      if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
      await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap('Choose photo');await tap('Auto');
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    final winner=Map.of(last),count=renders,scoreCount=scores,tiles=tileRequests;
    expect(find.text('Auto suggestions'),findsOneWidget);
    await tap('Previous edit ▾');await tap('Original');
    final hold=find.text('Hold to compare');
    final viewer=find.byType(InteractiveViewer);
    final bounds=tester.getRect(viewer),controlBounds=tester.getRect(hold);
    final focusOutline=find.byKey(const ValueKey('auto-reference-focus-outline'));
    Color outlineColor()=>((tester.widget<DecoratedBox>(focusOutline).decoration as BoxDecoration).border! as Border).top.color;
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_REFERENCE_CAPTURE'];
      if(dir==null||!desktop)return;
      final currentImage=find.descendant(of:viewer,matching:find.byType(Image));
      if(currentImage.evaluate().isNotEmpty){
        await tester.runAsync(()=>precacheImage(tester.widget<Image>(currentImage).image,tester.element(currentImage)));
        await tester.pumpAndSettle();
      }
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${large?'light':'dark'}-$phase.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Uint8List? displayed(){
      final image=find.descendant(of:viewer,matching:find.byType(Image));
      if(image.evaluate().isEmpty)return null;
      return (tester.widget<Image>(image).image as MemoryImage).bytes;
    }
    expect(displayed(),png);
    await capture('before-focus');
    bool focused(){
      final primary=FocusManager.instance.primaryFocus;
      if(primary==null||primary is FocusScopeNode)return false;
      final context=primary.context;
      bool found=false;tester.element(hold).visitAncestorElements((e){
        if(identical(e,context)){found=true;return false;}return true;
      });return found;
    }
    // Traverse from the actual popup to the quick comparison, not an
    // artificially requested focus node. A text-only Listener is skipped.
    for(int i=0;i<40&&!focused();i++){
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);await tester.pump();
    }
    expect(focused(),isTrue,reason:'Tab must reach Hold to compare');
    expect(outlineColor(),isNot(Colors.transparent));
    expect(tester.getRect(hold),controlBounds);await capture('focused');
    final node=find.bySemanticsLabel('Hold to compare');
    expect(node,findsOneWidget);
    expect(tester.getSemantics(node).getSemanticsData().hasAction(ui.SemanticsAction.tap),isTrue);
    Future<void> key(LogicalKeyboardKey key)async{
      await tester.sendKeyEvent(key);await tester.pumpAndSettle();
    }
    await key(LogicalKeyboardKey.space);
    expect(referenceRequests,1);expect(displayed(),isNull);
    await key(LogicalKeyboardKey.space);expect(displayed(),png);
    await key(LogicalKeyboardKey.enter);
    expect(referenceRequests,2);expect(displayed(),original);await capture('reference');
    await key(LogicalKeyboardKey.enter);expect(displayed(),png);
    // A real semantic activation is a toggle, not a physical long press.
    Future<void> semanticTap()async{
      final n=tester.getSemantics(node);
      tester.binding.pipelineOwner.semanticsOwner!.performAction(n.id,ui.SemanticsAction.tap);
      await tester.pumpAndSettle();
    }
    await semanticTap();expect(displayed(),original);
    expect(tester.getSemantics(node).getSemanticsData().hasFlag(ui.SemanticsFlag.isToggled),isTrue);
    await semanticTap();expect(displayed(),png);
    await key(LogicalKeyboardKey.space);expect(displayed(),original);
    await key(LogicalKeyboardKey.tab);expect(displayed(),png,reason:'Focus leaving restores result');
    expect(outlineColor(),Colors.transparent);
    // Pointer interaction remains immediate and cancels on release.
    final gesture=await tester.startGesture(tester.getCenter(hold));await tester.pumpAndSettle();
    expect(displayed(),original);
    await gesture.cancel();await tester.pumpAndSettle();expect(displayed(),png);
    final second=await tester.startGesture(tester.getCenter(hold));await tester.pumpAndSettle();
    expect(displayed(),original);await second.up();await tester.pumpAndSettle();expect(displayed(),png);
    await semanticTap();expect(displayed(),original);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpAndSettle();
    expect(displayed(),png,reason:'Backgrounding restores the result');
    expect(referenceRequests,2);expect(tileRequests,tiles);
    expect(tester.getRect(viewer),bounds);expect(last,winner);expect(renders,count);expect(scores,scoreCount);
    expect(find.text('Auto suggestions'),findsOneWidget);
    expect(tester.takeException(),isNull);await tester.pumpWidget(const SizedBox.shrink());semantics.dispose();
    debugDefaultTargetPlatformOverride=null;
  });
}
