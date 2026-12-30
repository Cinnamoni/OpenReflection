// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final dpr in [1.0,1.25,2.0])testWidgets('Windows decoded proof retains its painted layer through inspection motion (DPR $dpr)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=Size(1440*dpr,900*dpr);tester.view.devicePixelRatio=dpr;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=(await tester.runAsync(()async{
      final recorder=ui.PictureRecorder();
      final canvas=Canvas(recorder);
      canvas.drawColor(Colors.teal,BlendMode.src);
      for(int i=0;i<16;i++){
        canvas.drawRect(Rect.fromLTWH(i*75.0,0,75,1600),
          Paint()..color=Colors.primaries[i%Colors.primaries.length]);
      }
      final picture=recorder.endRecording(),image=await picture.toImage(1200,1600);
      try{return (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();}
      finally{image.dispose();picture.dispose();}
    }))!;
    int renders=0,drafts=0,snapshots=0;
    Map recipe={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':case 'smartImage':return [];
        case 'pick':case 'saveProject':case 'releaseSource':return true;
        case 'source':return [-1,800,1000,1];
        case 'snapshot':snapshots++;return png;
        case 'draft':drafts++;return null;
        case 'render':renders++;recipe=Map.of(call.arguments as Map);return {'bytes':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pump();
    await tester.pump(const Duration(milliseconds:350));
    await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:100)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-section-Adjust')));await tester.pumpAndSettle();
    final proof=find.byKey(const ValueKey('editor-byte-proof'));
    final raw=find.descendant(of:proof,matching:find.byType(RawImage));
    final viewport=find.ancestor(of:proof,matching:find.byWidgetPredicate((w)=>w is GestureDetector&&w.onScaleStart!=null)).first;
    final area=tester.getRect(viewport),point=area.center+Offset(area.width*.13,area.height*.08);
    Future<void> wheel(double delta)async{
      await tester.sendEventToBinding(PointerScrollEvent(position:point,scrollDelta:Offset(0,delta),kind:PointerDeviceKind.mouse));
      await tester.pump(const Duration(milliseconds:16));
    }
    // Warm up zoom and nearest-neighbour filtering. All measured frames
    // then use the same geometry, image, filter and alternating increments.
    await wheel(-240);await tester.pumpAndSettle();
    final object=tester.renderObject<RenderImage>(raw);
    final decoded=object.image!;
    expect((decoded.width,decoded.height),(1200,1600));
    RenderObject? ancestor=object;
    while(ancestor!=null&&!ancestor.isRepaintBoundary){
      final parent=ancestor.parent;ancestor=parent is RenderObject?parent:null;
    }
    expect(ancestor,isNotNull);
    final surface=ancestor!;
    expect(surface.isRepaintBoundary,isTrue);
    final layer=surface.debugLayer;
    expect(layer,isA<OffsetLayer>());
    final before=Map.of(recipe),initial=(renders,drafts,snapshots);
    final bytes=(tester.widget<Image>(proof).image as MemoryImage).bytes;
    expect(listEquals(bytes,png),isTrue);
    int paints=0,visibleChanges=0;
    debugOnProfilePaint=(child){if(identical(child,object))paints++;};
    try{
      for(int i=0;i<40;i++){
        final old=tester.getRect(proof);
        await wheel(i.isEven?-20:20);
        final current=tester.getRect(proof);
        if((current.width-old.width).abs()>.001)visibleChanges++;
        expect(identical(tester.renderObject<RenderImage>(raw),object),isTrue);
        expect(identical(object.image,decoded),isTrue);
        expect(identical(surface.debugLayer,layer),isTrue);
        expect(identical((tester.widget<Image>(proof).image as MemoryImage).bytes,bytes),isTrue);
        expect((renders,drafts,snapshots),initial);expect(recipe,before);
      }
    }finally{debugOnProfilePaint=null;}
    // Diagnostic paint callback count, not engine/GPU timing.
    print('Windows inspection DPR $dpr: $visibleChanges transforms / 40 frames, decoded-image paint callbacks=$paints, extra renders/drafts/snapshots=0/0/0');
    expect(visibleChanges,40);
    expect(paints,0,reason:'A transform-only inspection must retain the decoded pixels instead of repainting them.');
    // Positive control: changing actual filter quality back to fitted
    // presentation repaints the decoded image, so the counter is live.
    int controlPaints=0;
    debugOnProfilePaint=(child){if(identical(child,object))controlPaints++;};
    try{
      final reset=find.byTooltip('Reset inspection zoom (Ctrl+0)');
      await tester.tap(reset.evaluate().isNotEmpty?reset:find.byTooltip('Reset inspection zoom'));
      await tester.pumpAndSettle();
    }finally{debugOnProfilePaint=null;}
    expect(controlPaints,greaterThan(0));
    print('Positive-control decoded-image paint callbacks=$controlPaints');
    expect((renders,drafts,snapshots),initial);
    expect(recipe,before);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
