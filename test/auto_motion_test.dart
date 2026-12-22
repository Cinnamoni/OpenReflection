import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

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
              if (active) SizedBox(width: 100, height: 130, child: CustomPaint(
                  key: const ValueKey('outline'), painter: v.outline())),
            ]);
          });
      }),
    )));
    expect(visuals.indeterminate, isTrue);
    expect(visuals.progress.value, 0);
    expect(tester.getSize(find.byKey(const ValueKey('bar'))).height, 5);
    try {
      expect(find.bySemanticsLabel('Auto progress'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
    final initialBuilds = builds;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(visuals.flow.value, greaterThan(0));
    expect(visuals.progress.value, 0);
    expect(builds, initialBuilds);

    update(() => fraction = .24);
    await tester.pump();
    expect(visuals.indeterminate, isFalse);
    final stoppedFlow = visuals.flow.value;
    await tester.pump(const Duration(milliseconds: 80));
    final a = visuals.progress.value;
    expect(a, greaterThan(0));
    expect(a, lessThan(.24));
    // A repeated status update must not restart the 200 ms motion.
    update(() {});
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(visuals.progress.value, closeTo(.24, .001));
    expect(visuals.flow.value, stoppedFlow);

    update(() => fraction = .46);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final b = visuals.progress.value;
    expect(b, greaterThan(.24));
    expect(b, lessThan(.46));
    update(() => fraction = .7);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(visuals.progress.value, closeTo(.7, .001));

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
      for (final us in cadence) {
        await tester.pump(Duration(microseconds: us));
      }
      expect(visuals.progress.value, closeTo(.8, .001));
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  for (final setting in ['reduced motion', 'power saving', 'ticker disabled']) {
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
                fraction: fraction, conserve: setting == 'power saving',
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
    await tester.pump(const Duration(milliseconds: 300));
    expect(visuals.flow.value, greaterThan(0));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    final flow = visuals.flow.value;
    await tester.pump(const Duration(milliseconds: 300));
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
}

