// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'motion_frames.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final reduced in [false,true])
  testWidgets('Auto stage instructions remain visible at each native handoff (reduced=$reduced)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final analysis=Completer<void>();
    final stages={for(final width in [150,300,600,1200])width:Completer<void>()};
    final started=<int>{};final cancelRequests=<Object?>[];
    bool holdAnalysis=false;
    Future<void> holdStage(int width)async{if(started.add(width))await stages[width]!.future;}
    List<num> metrics(int width)=>width==1200?<num>[0,0,0,0]:<num>[65,.5,100];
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
        case 'smartImage':
          if(holdAnalysis)await analysis.future;
          return [for(final title in ['Contours','Softer tones','Crisper detail'])
            {'title':title,'profile':'Anime','color':'Skipper','Brightness':8}];
        case 'scorePreviewBatch':
          final width=call.arguments['previewWidth'] as int;
          await holdStage(width);
          return [for(final _ in call.arguments['candidates'] as List)metrics(width)];
        case 'scorePreview':
          if(call.arguments['autoMetrics']!=true)return 65.0;
          final width=call.arguments['previewWidth'] as int;
          await holdStage(width);return metrics(width);
        case 'closeOptions':cancelRequests.add(call.arguments);return null;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Choose photo'));await tester.pumpAndSettle();
    holdAnalysis=true;
    await tester.tap(find.text('Auto'));await tester.pump();
    double opacityOf(Finder child)=>tester.widgetList<Opacity>(find.ancestor(of:child,matching:find.byType(Opacity)))
      .fold(1.0,(a,b)=>a*b.opacity);
    double opacity(String label)=>opacityOf(find.text(label));
    final initialBar=find.byType(app.OperationProgressBar);
    expect(initialBar,findsOneWidget);
    expect(find.text('Analysing colours'),findsOneWidget);
    debugPrint('Auto initial instruction opacity=${opacity('Analysing colours')} bar=${opacityOf(initialBar)} (reduced=$reduced)');
    expect(opacity('Analysing colours'),closeTo(1,.01),reason:'The focused editor must explain itself on the first frame of Auto.');
    expect(opacityOf(initialBar),closeTo(1,.01),reason:'The indeterminate cue must be visible immediately.');
    expect(tester.widget<app.OperationProgressBar>(initialBar).sweep,isTrue);
    expect(tester.widget<IconButton>(find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Cancel Auto')).onPressed,isNotNull);
    await pumpMotion(tester,420);
    expect(find.text('Analysing colours'),findsWidgets);
    // Select the actual stage Text widget, not the progress semantic label.
    final first=find.text('Analysing colours');
    expect(first,findsOneWidget);expect(opacity('Analysing colours'),closeTo(1,.01));
    final bounds=tester.getRect(find.byType(Texture).first);
    final observed=<double>[];
    Future<void> handoff(Completer<void> previous,int nextWidth,String title)async{
      previous.complete();
      await tester.pump(); // true stage change, no visual time advance
      if(find.text(title).evaluate().isEmpty)await tester.pump();
      expect(started,contains(nextWidth));expect(find.text(title),findsOneWidget);
      final motion=tester.widget<app.AutoProgressMotion>(find.byType(app.AutoProgressMotion));
      expect(motion.stage,nextWidth);
      if(nextWidth==150){expect(motion.fraction,isNull);}
      else{
        final confirmed={300:.24,600:.46,1200:.70}[nextWidth]!;
        expect(motion.fraction,closeTo(confirmed,.001));
        expect(tester.widget<app.OperationProgressBar>(find.byType(app.OperationProgressBar)).progress.value,
          lessThanOrEqualTo(confirmed+.001));
      }
      final alpha=opacity(title);observed.add(alpha);
      debugPrint('$title first-frame opacity=$alpha (reduced=$reduced)');
      expect(tester.getRect(find.byType(Texture).first),bounds);
      await pumpMotion(tester,220);
      expect(opacity(title),closeTo(1,.01));
    }
    await handoff(analysis,150,'Comparing profiles');
    await handoff(stages[150]!,300,'Testing ink patterns');
    await handoff(stages[300]!,600,'Refining results');
    await handoff(stages[600]!,1200,'Verifying finalists');
    expect(observed,everyElement(closeTo(1,.01)),reason:'The new stage label must not blank out.');
    expect(find.byKey(const ValueKey('auto-complete')),findsNothing);
    await tester.tap(find.byTooltip('Cancel Auto'));await tester.pump();
    stages[1200]!.complete();await tester.pumpAndSettle();
    expect(cancelRequests.last,isTrue);
    expect(find.byKey(const ValueKey('auto-progress')),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
