// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'motion_frames.dart';
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('First actual Auto scoring reply keeps the outgoing sweep continuous',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),first=Completer<List<List<num>>>(),second=Completer<List<List<num>>>();
    int batches=0,firstCount=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',
          for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],
          'defaultColor':0,'Color':['Off','Skipper','Cel Colour'],
          'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
            'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis',
            'Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':case 'snapshot':return png;
        case 'render':return {'texture':33};
        case 'draft':return {'texture':22};
        case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail'])
          {'title':title,'profile':'Anime','color':'Skipper','Brightness':8}];
        case 'scorePreviewBatch':
          batches++;
          if(batches==1){firstCount=(call.arguments['candidates'] as List).length;return first.future;}
          return second.future;
        case 'scorePreview':return 65.0;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Choose photo'));await tester.pumpAndSettle();
    await tester.tap(find.text('Auto'));await tester.pump();
    await pumpMotion(tester,640);
    expect(firstCount,8);
    final bar=find.byType(app.OperationProgressBar);
    app.OperationProgressBar current()=>tester.widget<app.OperationProgressBar>(bar);
    expect(current().sweep,isTrue);
    expect(current().progress.value,0);
    final phase=current().flow!.value;
    expect(phase,inExclusiveRange(.30,.60));
    final boundary=find.descendant(of:bar,matching:find.byType(RepaintBoundary));
    Future<({Uint8List pixels,int width})> capture()async=>(await tester.runAsync(()async{
      final image=await tester.renderObject<RenderRepaintBoundary>(boundary).toImage();
      try{return (pixels:Uint8List.fromList((await image.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List()),width:image.width);}
      finally{image.dispose();}
    }))!;
    final before=await capture();
    first.complete([for(int i=0;i<firstCount;i++)<num>[65,.5,100]]);
    await tester.pump(); // no visual time elapses as the first score arrives
    expect(current().sweep,isFalse);
    expect(current().flow!.value,phase);
    final onset=await capture();
    expect(onset.width,before.width);
    int changed=0;
    for(int i=0;i<before.pixels.length;i+=4){
      if(List.generate(4,(j)=>before.pixels[i+j]!=onset.pixels[i+j]).any((b)=>b))changed++;
    }
    debugPrint('First-report transition changed $changed pixels at the same clock');
    expect(changed,0,reason:'The outgoing capsule must not blink off on the report frame');
    final semantic=tester.widget<Semantics>(find.byKey(const ValueKey('auto-progress')));
    expect(semantic.properties.value,isNot('0%'));
    expect(current().progress.value,0);
    final x=((phase+.16)*before.width).floor(),i=(2*before.width+x)*4;
    int dist(Uint8List a,Uint8List b)=>List.generate(3,(j)=>(a[i+j]-b[i+j]).abs()).reduce((a,b)=>a+b);
    await pumpMotion(tester,60);
    final fading=await capture();
    expect(current().progress.value,greaterThan(0));expect(current().flow!.value,phase);
    await pumpMotion(tester,100);
    final settled=await capture();
    final fullDifference=dist(before.pixels,settled.pixels);
    expect(fullDifference,greaterThan(40));
    expect(dist(fading.pixels,settled.pixels),inExclusiveRange(0,fullDifference));
    expect(current().progress.value,lessThan(.24));
    await tester.tap(find.byTooltip('Cancel Auto'));await tester.pump();
    second.complete([]);await tester.pumpAndSettle();
    expect(bar,findsNothing);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  for(final mode in ['normal','reduced','conserve','contrast'])testWidgets(
    'Auto handoff respects $mode and clears on cancellation',(tester)async{
    app.contrastMode.value=mode=='contrast';
    addTearDown(()=>app.contrastMode.value=false);
    var active=true,run=1;
    double? fraction;
    late StateSetter update;
    late app.AutoProgressVisuals motion;
    await tester.pumpWidget(MaterialApp(home:StatefulBuilder(builder:(context,set){
      update=set;
      return MediaQuery(data:MediaQuery.of(context).copyWith(disableAnimations:mode=='reduced'),
        child:app.AutoProgressMotion(active:active,run:run,fraction:fraction,conserve:mode=='conserve',
          builder:(_,visuals){motion=visuals;return const SizedBox.shrink();}));
    })));
    await tester.pump();
    await pumpMotion(tester,640);
    expect(motion.outgoingSweep!.value,0);
    final phase=motion.flow.value;
    update(()=>fraction=.20);await tester.pump();
    expect(motion.indeterminate,isFalse);
    expect(motion.flow.value,phase);
    expect(motion.outgoingSweep!.value,mode=='normal'?1:0);
    await pumpMotion(tester,60);
    if(mode=='normal')expect(motion.outgoingSweep!.value,inExclusiveRange(0,1));
    else expect(motion.outgoingSweep!.value,0);
    expect(motion.progress.value,lessThanOrEqualTo(.20));
    // Do not leave a retired cue or progress from a cancelled/restarted run.
    update((){active=false;run++;});await tester.pump();
    expect(motion.outgoingSweep!.value,0);
    expect(motion.progress.value,0);
    update((){active=true;run++;fraction=null;});await tester.pump();
    expect(motion.indeterminate,isTrue);
    expect(motion.outgoingSweep!.value,0);
    expect(motion.progress.value,0);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(),isNull);
  });

}
