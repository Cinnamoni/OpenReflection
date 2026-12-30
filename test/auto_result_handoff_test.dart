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
  testWidgets('Auto result banner is readable before the final render finishes (reduced=$reduced)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final analysis=Completer<void>();
    final render=Completer<Map>();
    bool holdRender=false;int finalRenders=0;
    final stages={for(final width in [150,300,600,1200])width:Completer<void>()};
    final started=<int>{};
    bool holdAnalysis=false;
    Future<void> holdStage(int width)async{if(started.add(width))await stages[width]!.future;}
    List<num> metrics(int width,Map recipe)=>width==1200?<num>[0,0,0,0]:<num>[recipe['Profile']==1&&recipe['Brightness']==8?98:60,.5,100];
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
        case 'render':finalRenders++;return holdRender?render.future:{'texture':33};
        case 'draft':return {'texture':22};
        case 'smartImage':
          if(holdAnalysis)await analysis.future;
          return [for(final title in ['Contours','Softer tones','Crisper detail'])
            {'title':title,'profile':'Anime','color':'Skipper','Brightness':8}];
        case 'scorePreviewBatch':
          final width=call.arguments['previewWidth'] as int;
          await holdStage(width);
          return [for(final recipe in call.arguments['candidates'] as List)metrics(width,recipe as Map)];
        case 'scorePreview':
          if(call.arguments['autoMetrics']!=true)return 65.0;
          final width=call.arguments['previewWidth'] as int;
          await holdStage(width);return metrics(width,call.arguments as Map);
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Choose photo'));await tester.pumpAndSettle();
    holdAnalysis=true;
    await tester.tap(find.text('Auto'));await tester.pump();
    await pumpMotion(tester,420);
    double opacity(String label)=>tester.widgetList<Opacity>(find.ancestor(of:find.text(label),matching:find.byType(Opacity)))
      .fold(1.0,(a,b)=>a*b.opacity);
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
    final before=finalRenders;
    holdRender=true;
    stages[1200]!.complete();
    await tester.pump();
    if(find.text('Applying best result').evaluate().isEmpty)await tester.pump();
    expect(find.text('Applying best result'),findsOneWidget);
    int borderAlpha(){
      final card=find.ancestor(of:find.text('Applying best result'),matching:find.byWidgetPredicate(
        (w)=>w is Material&&w.shape is RoundedRectangleBorder));
      final shape=tester.widget<Material>(card.first).shape! as RoundedRectangleBorder;
      return shape.side.color.alpha;
    }
    final alpha=opacity('Applying best result');
    debugPrint('Result first-frame opacity=$alpha (reduced=$reduced)');
    expect(alpha,closeTo(1,.01),reason:'The instruction cannot disappear when scoring hands off to the final render.');
    expect(tester.getRect(find.byType(Texture).first),bounds);
    expect(find.byKey(const ValueKey('auto-complete')),findsNothing);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton,'Compare')).onPressed,isNull);
    final firstBorder=borderAlpha();
    expect(firstBorder,reduced?95:0);
    await pumpMotion(tester,48);
    expect(borderAlpha(),reduced?95:inExclusiveRange(0,95));
    expect(opacity('Applying best result'),closeTo(1,.01));
    await pumpMotion(tester,302);
    expect(borderAlpha(),95);
    expect(finalRenders,before+1);
    expect(find.text('Applying best result'),findsOneWidget);
    expect(find.byKey(const ValueKey('auto-complete')),findsNothing);
    final pane=find.byKey(const ValueKey('auto-preview-pane'));
    final panel=find.byKey(const ValueKey('editor-controls-panel'));
    final focusedPane=tester.getRect(pane);
    debugPrint('Android geometry 360x740 Auto reduced=$reduced panel=${tester.getRect(panel)} viewport=$focusedPane');
    void disjoint(){expect(tester.getRect(pane).bottom,lessThanOrEqualTo(tester.getRect(panel).top+.01));}
    render.complete({'texture':33});
    await tester.pump();await tester.pump();
    // Reduced motion may reach the post-frame presentation callback one
    // pump later. Observe the first actual unlocked layout, at zero time.
    for(int i=0;i<5&&find.byKey(const ValueKey('drawerHandle')).evaluate().isEmpty;i++)await tester.pump();
    expect(find.byKey(const ValueKey('drawerHandle')),findsOneWidget);
    final firstPane=tester.getRect(pane);
    if(reduced){expect(firstPane,isNot(focusedPane));}
    else{expect(firstPane,focusedPane,reason:'Do not jump the artwork when the verified results sheet begins entering');}
    disjoint();
    expect(find.textContaining('Best score ·'),findsOneWidget);
    expect(find.byKey(const ValueKey('auto-complete')),findsOneWidget);
    for(int i=0;i<3&&find.text('Auto suggestions').evaluate().isEmpty;i++)await tester.pump();
    expect(find.text('Auto suggestions'),findsOneWidget,reason:'Do not delay the ranked results for an animation');
    await pumpMotion(tester,48);
    final middlePane=tester.getRect(pane);
    disjoint();
    await tester.pumpAndSettle();
    final settledPane=tester.getRect(pane);
    if(reduced){expect(middlePane,settledPane);expect(firstPane,settledPane);}
    else{expect(middlePane,isNot(firstPane));expect(middlePane,isNot(settledPane));}
    expect(settledPane,isNot(focusedPane));
    expect(find.text('Auto suggestions'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton,'Compare')).onPressed,isNotNull);
    expect(opacity(tester.widget<Text>(find.textContaining('Best score ·')).data!),closeTo(1,.01));
    await tester.pumpAndSettle();
    final completed=find.byKey(const ValueKey('auto-complete'));
    double checkFraction(){
      final check=find.descendant(of:completed,matching:find.byWidgetPredicate((w)=>
        w is CustomPaint&&w.painter.runtimeType.toString()=='_Check'));
      final dynamic painter=tester.widget<CustomPaint>(check).painter!;
      return painter.fraction as double;
    }
    expect(checkFraction(),1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(checkFraction(),1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(checkFraction(),1,reason:'Auto completion must not replay on resume');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
