import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'motion_frames.dart';
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async { await app.loadLanguagePacks(); });

  testWidgets('Auto eases confirmed progress over the next native reply', (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final first=Completer<List<List<num>>>();
    final second=Completer<List<List<num>>>();
    final clock=Stopwatch();
    int batches=0,firstCount=0,secondCount=0;
    Map texture()=>{'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,
            'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
              'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis',
              'Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':return [];
        case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':return png;
        case 'snapshot':return png;
        case 'render':return texture();
        case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail'])
          {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
        case 'scorePreviewBatch':
          final rows=call.arguments['candidates'] as List;
          batches++;
          if(batches==1){firstCount=rows.length;clock.start();return first.future;}
          if(batches==2){secondCount=rows.length;clock.stop();return second.future;}
          return [for(final _ in rows)<num>[65,.5,100]];
        case 'scorePreview':return call.arguments['autoMetrics']==true?<num>[65,.5,100]:65.0;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Choose photo'));await tester.pumpAndSettle();
    await tester.tap(find.text('Auto'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:50));
    expect(firstCount,8);
    app.AutoProgressMotion motion()=>tester.widget<app.AutoProgressMotion>(
      find.byType(app.AutoProgressMotion));
    expect(motion().fraction,isNull);
    // The editor's Stopwatch observes actual bridge reply latency rather
    // than fake frame time. Hold the first reply once, in real async.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds:300));
      first.complete([for(var i=0;i<firstCount;i++)<num>[65,.5,100]]);
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds:100));
    expect(secondCount,8);
    expect(motion().fraction,greaterThan(0));
    final measured=clock.elapsed.inMicroseconds;
    expect(measured,greaterThanOrEqualTo(250000));
    // The existing per-candidate estimate is about one eighth of this
    // reply; the animation needs the confirmed extent paced over the reply.
    expect(motion().expectedInterval!.inMicroseconds,
      greaterThanOrEqualTo(measured~/2));
    final confirmed=motion().fraction!;
    final bar=tester.widget<app.OperationProgressBar>(
      find.byType(app.OperationProgressBar)).progress;
    final before=bar.value;
    await pumpMotion(tester,80);
    expect(bar.value,inInclusiveRange(before,confirmed));
    await tester.tap(find.byTooltip('Cancel Auto'));
    second.complete([for(var i=0;i<secondCount;i++)<num>[65,.5,100]]);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('auto-progress')),findsNothing);
    expect(find.byKey(const ValueKey('auto-complete')),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
