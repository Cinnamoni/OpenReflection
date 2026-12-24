import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'motion_frames.dart';

M painter<M extends CustomPainter>(WidgetTester tester) => tester
    .widget<CustomPaint>(
        find.byWidgetPredicate((w) => w is CustomPaint && w.painter is M))
    .painter! as M;

Future<Uint8List> pixels(WidgetTester tester, Key key) async =>
    (await tester.runAsync(() async {
      final boundary =
          tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
      final image = await boundary.toImage();
      try {
        final data =
            (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        return Uint8List.fromList(data.buffer.asUint8List());
      } finally {
        image.dispose();
      }
    }))!;

void main() {
  test('Auto crystal bloom grows from the centre and covers each cell once', () {
    expect(app.MosaicPlan.cells.length, 100);
    expect(app.MosaicPlan.cells.toSet().length, 100);
    expect(app.MosaicPlan.cells.take(4).toSet(), {44,45,54,55});
    expect(app.MosaicPlan.cells.skip(96).toSet(), {0,9,90,99});
  });

  test('Auto tile flip eases out without changing its stagger or end', () {
    expect(app.MosaicPlan.flip(0, 0), 0);
    expect(app.MosaicPlan.flip(0, 155), closeTo(.875, 1e-9));
    expect(app.MosaicPlan.flip(0, 310), 1);
    expect(app.MosaicPlan.flip(99, 324), 0);
    expect(app.MosaicPlan.flip(99, 634), 1);
  });

  test('Fine Auto mosaic contains 100 × 100 unique cells in radial packets', () {
    final cells = app.CrystalGrid.cells;
    expect(app.CrystalGrid.side, 100);
    expect(cells.length, 10000);
    expect(cells.toSet().length, 10000);
    expect(cells.take(4).toSet(), {4949,4950,5049,5050});
    expect(cells.skip(9996).toSet(), {0,99,9900,9999});
    for (final progress in [0, 1, 30, 99, 100]) {
      expect(app.CrystalGrid.count(progress), progress * 100);
    }
    for (var packet = 0; packet < 100; packet++) {
      expect(cells.skip(packet * 100).take(100),
          contains(app.CrystalGrid.destination(packet)));
    }
    const frame = Rect.fromLTWH(0, 0, 300, 400);
    expect(app.CrystalGrid.tile(frame, 0), const Rect.fromLTWH(0, 0, 3, 4));
    expect(app.CrystalGrid.tile(frame, 9999), const Rect.fromLTWH(297, 396, 3, 4));
    expect(app.CrystalGrid.flip(0, 155), closeTo(.875, 1e-9));
    expect(app.CrystalGrid.flip(9999, 324), 0);
    expect(app.CrystalGrid.flip(9999, app.MosaicPlan.flipEnd), 1);
  });

  testWidgets('Dense crystal atlas paints the individual fine cells',
      (tester) async {
    const shot = ValueKey('fine-grid-pixels');
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(
      child: RepaintBoundary(key: shot, child: SizedBox(width: 300, height: 400,
        child: Stack(fit: StackFit.expand, children: [
          const ColoredBox(color: Color(0xff507080)),
          app.OperationFrameEffect(percent: 99, complete: false,
            lightweight: false, onFinish: () {}),
        ]))),
    ))));
    await pumpMotion(tester, 1100);
    expect(painter<app.MosaicTilePainter>(tester).crystals, 9900);
    final rgba = await pixels(tester, shot);
    expect(rgba.length, 300 * 400 * 4);
    // A single horizontal scan across the true artwork resolves far more
    // boundaries than the old ten coarse cells, not merely a changed count.
    var changes = 0;
    for (var x = 6; x < 295; x++) {
      final k = (199 * 300 + x) * 4;
      final difference = (rgba[k] - rgba[k - 4]).abs() +
          (rgba[k + 1] - rgba[k - 3]).abs() +
          (rgba[k + 2] - rgba[k - 2]).abs();
      if (difference > 8) changes++;
    }
    expect(changes, greaterThan(120));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Auto eases toward confirmed progress and retargets without jumping',
      (tester) async {
    late StateSetter update;
    late Animation<double> progress;
    var target = 0.0;
    var run = 1;
    var active = true, reduced = false;
    await tester.pumpWidget(MaterialApp(home: StatefulBuilder(
      builder: (context, setState) {
        update = setState;
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: app.AutoProgressMotion(active: active, run: run,
            fraction: target, conserve: false,
            expectedInterval: const Duration(milliseconds: 480),
            builder: (context, motion) {
              progress = motion.progress;
              return motion.bar(label: 'Auto progress');
            }));
      },
    )));
    update(() => target = .2);
    await tester.pump();
    await pumpMotion(tester, 120);
    final first = progress.value;
    expect(first, closeTo(.054054, .002));
    await pumpMotion(tester, 120);
    final midpoint = progress.value;
    expect(midpoint, closeTo(.135135, .002));
    // A short acceleration ramp avoids an abrupt start; a long cubic
    // braking tail then decelerates smoothly toward the confirmed value.
    expect(midpoint, greaterThan(first));
    await pumpMotion(tester, 120);
    expect(progress.value - midpoint, lessThan(midpoint - first));

    final before = progress.value;
    update(() => target = .4);
    await tester.pump();
    expect(progress.value, closeTo(before, .002));
    for (var i = 0; i < 12; i++) {
      final previous = progress.value;
      await pumpMotion(tester, 40);
      expect(progress.value, inInclusiveRange(previous, .4));
    }
    expect(progress.value, closeTo(.4, .001));
    // Native Auto reports can arrive in uneven bursts, then hold.
    for (final event in [(fraction: .45, frames: 2),
                         (fraction: .52, frames: 6),
                         (fraction: .54, frames: 1),
                         (fraction: .58, frames: 3)]) {
      final start = progress.value;
      update(() => target = event.fraction);
      await tester.pump();
      expect(progress.value, closeTo(start, .002));
      for (var frame = 0; frame < event.frames; frame++) {
        final prior = progress.value;
        await pumpMotion(tester, 40);
        expect(progress.value, inInclusiveRange(prior, target));
      }
    }
    await pumpMotion(tester, 600);
    expect(progress.value, closeTo(.58, .001));
    await pumpMotion(tester, 1000);
    expect(progress.value, closeTo(.58, .001));
    update(() {reduced = true; target = .6;});
    await tester.pump();
    expect(progress.value, .6);
    update(() {active = false;});
    await tester.pump();
    expect(progress.value, 0);
    update(() {reduced = false; active = true; run++; target = 0;});
    await tester.pump();
    expect(progress.value, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('One reported percent has visible flight frames before landing',
      (tester) async {
    const shot = ValueKey('mosaic-visual-test');
    late StateSetter update;
    int percent = 0;
    await tester.pumpWidget(RepaintBoundary(
        key: shot,
        child: MaterialApp(
          home: Scaffold(body: StatefulBuilder(builder: (context, setState) {
            update = setState;
            return Center(
                child: SizedBox(
                    width: 300,
                    height: 400,
                    child: Stack(fit: StackFit.expand, children: [
                      const ColoredBox(color: Colors.teal),
                      app.OperationFrameEffect(
                          percent: percent,
                          complete: false,
                          lightweight: true,
                          onFinish: () {}),
                    ])));
          })),
        )));
    await tester.pump();
    final idle = await pixels(tester, shot);
    update(() => percent = 1);
    await tester.pump();
    await pumpMotion(tester, 220);
    final tiles = painter<app.MosaicTilePainter>(tester);
    final flight = painter<app.MosaicFlightPainter>(tester);
    expect(tiles.tiles, 0);
    expect(flight.flying, 1);
    final first = await pixels(tester, shot);
    await pumpMotion(tester, 65);
    final second = await pixels(tester, shot);
    expect(listEquals(first, idle), isFalse,
        reason: 'Flight is actually painted');
    expect(listEquals(second, first), isFalse,
        reason: 'The painted flight moves');
    await pumpMotion(tester, 115);
    expect(tiles.tiles, 1);
    expect(tiles.crystals, 100);
    expect(flight.flying, 0);
  });

  // Retain the legacy regression identifier used by the CI manifest.
  // The same accessibility guarantee now applies to the crystal sparks.
  testWidgets(
      'Accessibility navigation keeps butterflies; reduced motion uses the border',
      (tester) async {
    late StateSetter update;
    var reduce = false;
    await tester.pumpWidget(MaterialApp(home: StatefulBuilder(
      builder: (context, setState) {
        update = setState;
        return MediaQuery(
            data: const MediaQueryData(accessibleNavigation: true)
                .copyWith(disableAnimations: reduce),
            child: Center(
                child: SizedBox(
                    width: 240,
                    height: 320,
                    child: Stack(fit: StackFit.expand, children: [
                      const ColoredBox(color: Colors.teal),
                      app.OperationFrameEffect(
                          percent: 15,
                          complete: false,
                          lightweight: false,
                          onFinish: () {}),
                    ]))));
      },
    )));
    await pumpMotion(tester, 420);
    expect(find.byType(app.OperationMosaic), findsOneWidget);
    update(() => reduce = true);
    await tester.pump();
    expect(find.byType(app.OperationMosaic), findsNothing);
    expect(tester.widget<app.NeonFrame>(find.byType(app.NeonFrame)).animate,
        isFalse);
  });

  testWidgets('Painted crystal reveal clears to the exact original artwork',
      (tester) async {
    const shot = ValueKey('crystal-reveal-artwork');
    late StateSetter update;
    var active = false, complete = false;
    var finished = 0;
    await tester.pumpWidget(RepaintBoundary(key: shot, child: MaterialApp(
      home: Scaffold(body: StatefulBuilder(builder: (context, setState) {
        update = setState;
        return Center(child: SizedBox(width: 240, height: 320,
          child: Stack(fit: StackFit.expand, children: [
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
              colors: [Colors.teal, Colors.amber],
              begin: Alignment.topLeft, end: Alignment.bottomRight))),
            app.OperationFrameEffect(percent: 99, complete: complete,
              active: active, lightweight: false, onFinish: () => finished++),
          ])));
      })),
    )));
    await tester.pump();
    final original = await pixels(tester, shot);
    update(() => active = true);
    await tester.pump();
    await pumpMotion(tester, 1100);
    final filled = await pixels(tester, shot);
    expect(painter<app.MosaicTilePainter>(tester).tiles, 99);
    expect(listEquals(filled, original), isFalse);
    expect(finished, 0);
    update(() => complete = true);
    await tester.pump();
    await pumpMotion(tester, 680);
    final revealing = await pixels(tester, shot);
    expect(listEquals(revealing, filled), isFalse);
    expect(listEquals(revealing, original), isFalse);
    await pumpMotion(tester, 1300);
    expect(finished, 1);
    expect(listEquals(await pixels(tester, shot), original), isTrue,
      reason: 'Completion must leave the actual artwork unobscured');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Batched progress and bare 100 do not skip landing or confirm completion',
      (tester) async {
    late StateSetter update;
    var percent = 0, finished = 0;
    var complete = false, active = true;
    await tester.pumpWidget(MaterialApp(home: StatefulBuilder(
      builder: (context, setState) {
        update = setState;
        return Center(
            child: SizedBox(
                width: 240,
                height: 320,
                child: Stack(fit: StackFit.expand, children: [
                  const ColoredBox(color: Colors.teal),
                  app.OperationFrameEffect(
                      percent: percent,
                      complete: complete,
                      active: active,
                      lightweight: false,
                      onFinish: () => finished++),
                ])));
      },
    )));
    final tiles = painter<app.MosaicTilePainter>(tester);
    update(() => percent = 100);
    await tester.pump();
    await pumpMotion(tester, 225);
    expect(tiles.tiles, 0);
    expect(painter<app.MosaicFlightPainter>(tester).flying,
        inInclusiveRange(1, 4));
    await pumpMotion(tester, 1050);
    expect(tiles.tiles, 99);
    expect(tiles.crystals, 9900);
    expect(tiles.revealMillis, lessThan(0));
    expect(finished, 0);
    update(() => complete = true);
    await tester.pump();
    await pumpMotion(tester, 670);
    expect(tiles.tiles, 100);
    expect(tiles.crystals, 10000);
    expect(tiles.revealMillis, inExclusiveRange(0, app.MosaicPlan.flipEnd));
    await pumpMotion(tester, 2500);
    expect(finished, 1);

    update(() {
      active = false;
      complete = false;
      percent = 0;
    });
    await tester.pump();
    update(() {
      active = true;
      percent = 65;
    });
    await tester.pump();
    await pumpMotion(tester, 120);
    update(() => active = false);
    await tester.pumpAndSettle();
    expect(find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is app.MosaicFlightPainter),
        findsNothing);
    expect(finished, 1);
  });
}

