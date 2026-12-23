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
    expect(flight.flying, 0);
  });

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
    expect(tiles.revealMillis, lessThan(0));
    expect(finished, 0);
    update(() => complete = true);
    await tester.pump();
    await pumpMotion(tester, 670);
    expect(tiles.tiles, 100);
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
