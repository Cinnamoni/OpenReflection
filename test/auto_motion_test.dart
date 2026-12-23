import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'motion_frames.dart';

void main() {
  testWidgets('Auto displays only reported progress and retargets smoothly',
      (tester) async {
    var active = true, run = 1;
    double? fraction;
    late StateSetter update;
    late app.AutoProgressVisuals visuals;
    var builds = 0;
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: StatefulBuilder(builder: (context, setState) {
        update = setState;
        return app.AutoProgressMotion(active: active, run: run,
          fraction: fraction, conserve: false, builder: (context, v) {
            visuals = v;
            builds++;
            return Column(children: [
              if (active) v.bar(key: const ValueKey('bar'), label: 'Auto progress',
                  value: fraction == null ? 'Analysing colours' :
                      '${(fraction! * 100).floor()}%'),
              if (active) v.percentage(key: const ValueKey('percent')),
              if (active) SizedBox(width: 100, height: 130, child: CustomPaint(
                  key: const ValueKey('outline'), painter: v.outline())),
            ]);
          });
      }),
    )));
    expect(visuals.indeterminate, isTrue);
    expect(visuals.progress.value, 0);
    final percentKey = find.byKey(const ValueKey('percent'));
    String displayed() => tester.widget<Text>(percentKey).data!;
    expect(displayed(), '—');
    final percentWidth = tester.getSize(percentKey).width;
    expect(tester.getSize(find.byKey(const ValueKey('bar'))).height, 5);
    try {
      expect(find.bySemanticsLabel('Auto progress'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
    final initialBuilds = builds;
    await tester.pump();
    await pumpMotion(tester, 300);
    expect(visuals.flow.value, greaterThan(0));
    expect(visuals.progress.value, 0);
    expect(builds, initialBuilds);

    update(() => fraction = .24);
    await tester.pump();
    expect(visuals.indeterminate, isFalse);
    expect(displayed(), '0%');
    expect(tester.widget<Semantics>(find.byKey(const ValueKey('bar')))
        .properties.value, '24%');
    final stoppedFlow = visuals.flow.value;
    await pumpMotion(tester, 80);
    final a = visuals.progress.value;
    expect(a, greaterThan(0));
    expect(a, lessThan(.24));
    expect(displayed(), '${(a * 100 + 1e-9).floor()}%');
    expect(tester.getSize(percentKey).width, percentWidth);
    // A repeated status update must not restart the 384 ms motion.
    update(() {});
    await tester.pump();
    await pumpMotion(tester, 320);
    expect(visuals.progress.value, closeTo(.24, .001));
    expect(displayed(), '24%');
    expect(visuals.flow.value, stoppedFlow);

    update(() => fraction = .46);
    await tester.pump();
    await pumpMotion(tester, 100);
    final b = visuals.progress.value;
    expect(b, greaterThan(.24));
    expect(b, lessThan(.46));
    update(() => fraction = .7);
    await tester.pump();
    await pumpMotion(tester, 800);
    expect(visuals.progress.value, closeTo(.7, .001));
    expect(displayed(), '70%');

    // Cancelling during interpolation removes both visuals immediately.
    update(() => fraction = .9);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    update(() { active = false; run++; });
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bar')), findsNothing);
    expect(find.byKey(const ValueKey('outline')), findsNothing);
    expect(visuals.progress.value, 0);
    update(() { active = true; run++; fraction = null; });
    await tester.pump();
    expect(visuals.progress.value, 0);
    expect(visuals.indeterminate, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('progress and sweep match elapsed time at different FPS',
      (tester) async {
    // Each cadence totals exactly 100 ms, including irregular dropped frames.
    const cadences = <List<int>>[
      [33333, 33333, 33334], // 30 FPS
      [16667, 16667, 16666, 16667, 16667, 16666], // 60 FPS
      [8333, 8333, 8334, 8333, 8333, 8334,
       8333, 8333, 8334, 8333, 8333, 8334], // 120 FPS
      [9000, 37000, 4000, 50000], // irregular
    ];
    double? expectedProgress, expectedFlow;
    for (final cadence in cadences) {
      double? fraction;
      late StateSetter update;
      late app.AutoProgressVisuals visuals;
      await tester.pumpWidget(MaterialApp(home: Scaffold(
        body: StatefulBuilder(builder: (context, setState) {
          update = setState;
          return app.AutoProgressMotion(active: true, run: 1,
            fraction: fraction, conserve: false, builder: (_, v) {
              visuals = v;
              return const SizedBox.shrink();
            });
        }),
      )));
      await tester.pump();
      for (final us in cadence) {
        await tester.pump(Duration(microseconds: us));
      }
      expectedFlow ??= visuals.flow.value;
      expect(visuals.flow.value, closeTo(expectedFlow, .001));
      expect(visuals.flow.value, closeTo(.0625, .001));

      update(() => fraction = .8);
      await tester.pump();
      for (final us in cadence) {
        await tester.pump(Duration(microseconds: us));
      }
      expectedProgress ??= visuals.progress.value;
      expect(visuals.progress.value, closeTo(expectedProgress, .001));
      expect(visuals.progress.value, greaterThan(0));
      expect(visuals.progress.value, lessThan(.8));
      await pumpMotion(tester, 1100);
      expect(visuals.progress.value, closeTo(.8, .001));
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('A stalled frame cannot skip the bar or the laser', (tester) async {
    var fraction = .4;
    late StateSetter update;
    late app.AutoProgressVisuals visuals;
    await tester.pumpWidget(MaterialApp(home: StatefulBuilder(builder: (_, set) {
      update = set;
      return app.AutoProgressMotion(active: true, run: 1, conserve: false,
          fraction: fraction, estimatedRemaining: const Duration(seconds: 10),
          builder: (_, v) {
            visuals = v;
            return const SizedBox.shrink();
          });
    })));
    await tester.pump();
    await pumpMotion(tester, 160);
    final before = visuals.progress.value;
    await tester.pump(const Duration(milliseconds: 10));
    final speed = visuals.progress.value - before;
    update(() => fraction = .45);
    await tester.pump();
    final start = visuals.progress.value;
    await tester.pump(const Duration(milliseconds: 10));
    expect(visuals.progress.value - start, closeTo(speed, speed * .05));
    final bar = visuals.progress.value;
    final edge = visuals.estimatedEdge!;
    final tip = edge.value;
    await tester.pump(const Duration(milliseconds: 850));
    expect(visuals.progress.value - bar, inExclusiveRange(0, .05));
    expect(edge.value - tip, closeTo(.005, .00001));
    await pumpMotion(tester, 800);
    expect(visuals.progress.value, .45);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('large progress reports traverse intermediate percentages',
      (tester) async {
    double? fraction = 0;
    late StateSetter update;
    late app.AutoProgressVisuals visuals;
    var conserve = false;
    var builds = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: StatefulBuilder(builder: (_, setState) {
        update = setState;
        return app.AutoProgressMotion(active: true, run: 1,
          fraction: fraction, conserve: conserve, builder: (_, v) {
            visuals = v;
            builds++;
            return v.percentage(key: const ValueKey('percent'));
          });
      }),
    )));
    int displayed() => int.parse(tester.widget<Text>(
        find.byKey(const ValueKey('percent'))).data!.replaceAll('%', ''));
    update(() => fraction = .6);
    await tester.pump();
    expect(displayed(), 0);
    final initialBuilds = builds;
    final intermediate = <int>{};
    var previous = 0;
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final value = displayed();
      expect(value, greaterThanOrEqualTo(previous));
      expect(value, lessThanOrEqualTo(60));
      expect(value - previous, lessThanOrEqualTo(2));
      expect(value, (visuals.progress.value * 100 + 1e-9).floor());
      intermediate.add(value);
      previous = value;
    }
    expect(intermediate.length, greaterThan(40));
    expect(displayed(), 60);
    expect(builds, initialBuilds);

    // A report that corrects the target to the current animated fraction
    // must cancel the old animation rather than continue toward 90%.
    update(() => fraction = .9);
    await tester.pump();
    await pumpMotion(tester, 80);
    final correction = visuals.progress.value;
    update(() => fraction = correction);
    await tester.pump();
    await pumpMotion(tester, 500);
    expect(visuals.progress.value, correction);
    update(() { conserve = true; fraction = .95; });
    await tester.pump();
    expect(visuals.animate,isFalse);
    expect(visuals.progressMotion,isTrue);
    expect(visuals.progress.value,correction);
    await pumpMotion(tester, 600);
    expect(displayed(), 95);
    expect(visuals.progress.value, .95);
  });

  for (final setting in ['reduced motion', 'ticker disabled']) {
    testWidgets('Auto uses static progress with $setting', (tester) async {
      double? fraction;
      late StateSetter update;
      late app.AutoProgressVisuals visuals;
      await tester.pumpWidget(MaterialApp(home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(disableAnimations: setting == 'reduced motion'),
          child: TickerMode(enabled: setting != 'ticker disabled',
            child: StatefulBuilder(builder: (context, setState) {
              update = setState;
              return app.AutoProgressMotion(active: true, run: 1,
                fraction: fraction, conserve: false,
                builder: (context, v) {
                  visuals = v;
                  return v.bar(label: 'Auto progress');
                });
            })),
        ),
      )));
      await tester.pumpAndSettle();
      expect(visuals.animate, isFalse);
      expect(visuals.flow.value, 0);
      expect(visuals.progress.value, 0);
      update(() => fraction = .7);
      await tester.pump();
      expect(visuals.progress.value, .7);
      expect(visuals.flow.value, 0);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Auto stops motion in the background and resumes safely',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(() => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed));
    double? fraction;
    late StateSetter update;
    late app.AutoProgressVisuals visuals;
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: StatefulBuilder(builder: (context, setState) {
        update = setState;
        return app.AutoProgressMotion(active: true, run: 1,
          fraction: fraction, conserve: false, builder: (context, v) {
            visuals = v;
            return v.bar(label: 'Auto progress');
          });
      }),
    )));
    await tester.pump();
    await pumpMotion(tester, 300);
    expect(visuals.flow.value, greaterThan(0));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    final flow = visuals.flow.value;
    await pumpMotion(tester, 300);
    expect(visuals.animate, isFalse);
    expect(visuals.flow.value, flow);
    update(() => fraction = .46);
    await tester.pump();
    expect(visuals.progress.value, .46);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(visuals.animate, isTrue);
    expect(visuals.progress.value, .46);
    expect(visuals.flow.value, flow);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  test('Measured cadence adapts per work unit and resets for each phase',(){
    final cadence=app.OperationCadence();
    expect(cadence.estimate(1),isNull);
    cadence.observe(const Duration(milliseconds:800),units:2);
    expect(cadence.estimate(5),const Duration(seconds:2));
    cadence.observe(const Duration(seconds:2));
    expect(cadence.estimate(1)!.inMilliseconds,1120);
    expect(cadence.estimate(9)!.inMilliseconds,10080);
    cadence.reset();expect(cadence.estimate(1),isNull);
    expect(cadence.samples,0);
  });

  testWidgets('Nine-step native stage uses measured cadence without false progress',(tester)async{
    double? fraction=.7;
    var stage=1200;
    Duration interval=const Duration(seconds:3);
    late StateSetter update;
    late app.AutoProgressVisuals visuals;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(_,setState){
      update=setState;
      return app.AutoProgressMotion(active:true,run:1,stage:stage,fraction:fraction,
        expectedInterval:interval,conserve:false,builder:(_,v){visuals=v;return v.percentage(key:const ValueKey('paced-percent'));});
    }))));
    await tester.pump();await pumpMotion(tester, 3000);
    expect(visuals.progress.value,closeTo(.7,.001));
    for(var step=1;step<=9;step++){
      final target=.7+.3*step/9;
      update(()=>fraction=target);await tester.pump();
      final start=visuals.progress.value;
      var prior=start;
      // Motion persists across the three-second report cadence rather than
      // racing through a 3.3-point batch and waiting at its end.
      for(var frame=1;frame<=25;frame++){
        await pumpMotion(tester, 100);
        final v=visuals.progress.value;
        expect(v,greaterThan(prior));
        expect(v,lessThanOrEqualTo(target+1e-8));
        prior=v;
      }
      expect(visuals.progress.value,lessThan(target));
      await pumpMotion(tester, 500);
      expect(visuals.progress.value,closeTo(target,.001));
    }
    expect(visuals.progress.value,closeTo(1,.001));
  });

  testWidgets('A slower upcoming resolution retimes only the remaining confirmed extent',(tester)async{
    double? fraction=0;
    var stage=300;
    Duration interval=const Duration(milliseconds:200);
    late StateSetter update;
    late app.AutoProgressVisuals visuals;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(_,setState){
      update=setState;
      return app.AutoProgressMotion(active:true,run:1,stage:stage,fraction:fraction,
        expectedInterval:interval,conserve:false,builder:(_,v){visuals=v;return const SizedBox.shrink();});
    }))));
    update(()=>fraction=.46);await tester.pump();
    await pumpMotion(tester, 100);
    final before=visuals.progress.value;
    update((){stage=600;interval=const Duration(seconds:3);});await tester.pump();
    await pumpMotion(tester, 700);
    expect(visuals.progress.value,greaterThan(before));
    expect(visuals.progress.value,lessThan(.46));
    await pumpMotion(tester, 3000);
    expect(visuals.progress.value,closeTo(.46,.001));
    // A second idle interval must not invent any further completed work.
    await pumpMotion(tester, 5000);
    expect(visuals.progress.value,closeTo(.46,.001));
  });

  test('Edge advances at uniform speed across sparse work reports and frame rates',(){
    for(final cadence in [const Duration(milliseconds:100),const Duration(milliseconds:20),const Duration(milliseconds:10)]){
      final timeline=app.SteadyEdgeTimeline()..revise(const Duration(seconds:30));
      final steps=3000000~/cadence.inMicroseconds;
      for(var batch=0;batch<9;batch++){
        for(var f=0;f<steps;f++){
          final before=timeline.position;
          timeline.advance(cadence);
          expect(timeline.position-before,closeTo(cadence.inMicroseconds/30e6,1e-8));
        }
        final before=timeline.position,velocity=timeline.velocity;
        timeline.revise(Duration(seconds:30-(batch+1)*3));
        expect(timeline.position,before,reason:'Work reports do not reposition the edge.');
        expect(timeline.velocity,velocity,reason:'No per-report speed restart.');
      }
      expect(timeline.position,closeTo(.9,1e-7));
    }
  });

  test('ETA correction eases speed; only confirmed completion fills the perimeter',(){
    final timeline=app.SteadyEdgeTimeline()..revise(const Duration(seconds:30));
    timeline.advance(const Duration(seconds:5));
    final before=timeline.position,velocity=timeline.velocity;
    timeline.revise(const Duration(seconds:55));
    expect(timeline.position,before);expect(timeline.velocity,velocity);
    timeline.advance(const Duration(milliseconds:16));
    expect(timeline.velocity,lessThan(velocity));
    expect(timeline.velocity,greaterThan(velocity*.95));
    final position=timeline.position;
    timeline.advance(const Duration(seconds:60));
    expect(timeline.position,greaterThan(position));
    expect(timeline.position,lessThan(1));
    timeline.advance(const Duration(seconds:60));
    expect(timeline.position,app.SteadyEdgeTimeline.pendingCap);
    timeline.finish();
    final terminalStart=timeline.position;
    timeline.advance(const Duration(milliseconds:100));
    expect(timeline.position,greaterThan(terminalStart));
    expect(timeline.position,lessThan(1));
    timeline.advance(const Duration(seconds:1));expect(timeline.position,1);
  });

  test('Auto whole-operation time plan learns widths and counts from completed work',(){
    final plan=app.AutoDurationPlan()..start({150:100,300:24,600:12,1200:8});
    final initial=plan.remaining();
    plan.beginStage(150,100);
    for(var n=0;n<15;n++)plan.observe(const Duration(milliseconds:20));
    expect(plan.remaining().inMilliseconds,lessThan(initial.inMilliseconds));
    plan.beginStage(300,24);
    plan.observe(const Duration(milliseconds:120));
    plan.beginStage(600,9);
    plan.observe(const Duration(milliseconds:450));
    plan.beginStage(1200,8);
    plan.observe(const Duration(milliseconds:2000));
    expect(plan.remaining(),const Duration(seconds:14));
    for(var i=0;i<7;i++)plan.observe(const Duration(seconds:2));
    expect(plan.remaining(),Duration.zero);
    plan.start({150:100,300:24,600:9,1200:8});
    expect(plan.remaining(),const Duration(milliseconds:24930));
  });

  testWidgets('Estimated Auto edge continues between reports and finishes only on success',(tester)async{
    var active=true,finishing=false;
    var fraction=.0;
    Duration? remaining=const Duration(seconds:30);
    late StateSetter update;
    late app.AutoProgressVisuals visuals;
    var finishes=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(_,setState){
      update=setState;
      return app.AutoProgressMotion(active:active,run:1,fraction:fraction,conserve:false,
        stage:600,estimatedRemaining:remaining,finishing:finishing,onFinish:()=>finishes++,
        builder:(_,v){visuals=v;return v.percentage(key:const ValueKey('confirmed'));}
      );
    }))));
    await tester.pump();await pumpMotion(tester, 3000);
    final edge=visuals.estimatedEdge!;
    expect(edge.value,closeTo(.1,.001));
    expect(visuals.progress.value,0);
    update((){fraction=.24;remaining=const Duration(seconds:27);});await tester.pump();
    expect(visuals.estimatedEdge,same(edge));expect(edge.value,closeTo(.1,.001));
    await pumpMotion(tester, 3000);
    expect(edge.value,closeTo(.2,.001));
    expect(visuals.progress.value,closeTo(.24,.001));
    await pumpMotion(tester, 50000);
    expect(edge.value,lessThan(1));expect(finishes,0);
    update((){active=false;finishing=true;fraction=1;remaining=Duration.zero;});
    await tester.pump();await pumpMotion(tester, 1000);await tester.pump();
    expect(edge.value,1);expect(finishes,1);
    update(()=>finishing=false);await tester.pumpAndSettle();
    expect(visuals.estimatedEdge,isNull);
  });

  testWidgets('Auto keeps the same edge clock through thermal and power-budget changes at 120 Hz',(tester)async{
    var conserve=false;
    var fraction=.0;
    late StateSetter update;
    late app.AutoProgressVisuals visuals;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(_,setState){
      update=setState;
      return app.AutoProgressMotion(active:true,run:1,fraction:fraction,
        conserve:conserve,stage:600,estimatedRemaining:const Duration(seconds:30),
        builder:(_,v){visuals=v;return v.percentage();}
      );
    }))));
    await tester.pump();
    final edge=visuals.estimatedEdge!;
    await pumpMotion(tester, 3000);
    final start=edge.value;
    update((){conserve=true;fraction=.46;});
    await tester.pump();
    expect(visuals.animate,isFalse);
    expect(visuals.progressMotion,isTrue);
    expect(visuals.lightweight,isTrue);
    expect(visuals.estimatedEdge,same(edge));expect(edge.value,start);
    // 120 Hz frame intervals, not 9 discrete native work updates.
    for(var i=0;i<120;i++){
      final before=edge.value;
      await tester.pump(const Duration(microseconds:8333));
      expect(edge.value,greaterThan(before));
      expect(edge.value-before,lessThan(.001));
    }
    expect(edge.value,greaterThan(start+.02));
    update(()=>conserve=false);await tester.pump();
    expect(visuals.estimatedEdge,same(edge));
    expect(visuals.animate,isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('Timing diagnostics use the actual display refresh budget',(){
    final stats=app.OperationFrameStats(120,lightweight:true);
    stats.observe(ui.FrameTiming(vsyncStart:1000,buildStart:2000,buildFinish:12000,
      rasterStart:12000,rasterFinish:16000,rasterFinishWallTime:16000));
    stats.observe(ui.FrameTiming(vsyncStart:20000,buildStart:30000,buildFinish:33000,
      rasterStart:33000,rasterFinish:44000,rasterFinishWallTime:44000));
    expect(stats.samples,2);
    expect(stats.lateBuild,1);expect(stats.lateRaster,1);expect(stats.lateVsync,1);
    expect(stats.maxBuild,10000);expect(stats.maxRaster,11000);
    expect(stats.summary,contains('120 Hz'));
    expect(stats.summary,contains('lightweight'));
  });

}

