import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

Map<String, Object> state(String text, int percent,
        {bool busy = true, bool accepted = false}) =>
    {
      'busy': busy,
      'accepted': accepted,
      'percent': percent,
      'text': text,
      'log': 'technical detail: $text'
    };

void main() {
  test('connection states are consolidated without hiding unknown messages',
      () {
    app.TransferPhase phase(String text,
            {bool busy = true, bool accepted = false}) =>
        app.transferPhase(
            busy: busy,
            preparing: false,
            accepted: accepted,
            attempted: true,
            text: text);
    expect(phase('Tap the NFC corner of your frame'), app.TransferPhase.tap);
    expect(phase('Lift the phone and tap again'), app.TransferPhase.tap);
    expect(phase('Move your phone away from the NFC corner'),
        app.TransferPhase.detected);
    for (final text in ['Connecting to frame', 'Checking frame services']) {
      expect(phase(text), app.TransferPhase.connecting);
    }
    for (final text in [
      'Negotiating packet size',
      'Enabling frame replies',
      'Checking frame access'
    ]) {
      expect(phase(text), app.TransferPhase.preparingTransfer);
    }
    expect(phase('Allow nearby devices'), app.TransferPhase.other);
    expect(phase('Waiting for the frame'), app.TransferPhase.confirming);
    expect(
        phase('Waiting for the frame', busy: false), app.TransferPhase.failed);
    expect(phase('Your frame is refreshing.', busy: false, accepted: true),
        app.TransferPhase.accepted);
  });

  test('image reveals only reported data; COMMIT is distinct from acceptance',
      () {
    for (final p in [0, 25, 50, 75, 99]) {
      expect(app.transferRevealTarget(app.TransferPhase.sending, p), p / 100);
    }
    expect(app.transferRevealTarget(app.TransferPhase.tap, -1), 0);
    expect(app.transferRevealTarget(app.TransferPhase.confirming, 99), 1);
    expect(app.transferRevealTarget(app.TransferPhase.accepted, 100), 1);
  });

  testWidgets('smoothly retargets acknowledged progress without overshoot',
      (tester) async {
    final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
    var current = state('Sending photo', 20);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge, (call) async => current);
    addTearDown(() => messenger.setMockMethodCallHandler(app.bridge, null));
    await tester.pumpWidget(MaterialApp(
        home: app.Review(png, 'Review photo', hardware: 'skipper')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send to frame'));
    await tester.pump();
    double fraction() =>
        tester
            .widget<ClipRect>(find.byKey(const ValueKey('transferReveal')))
            .clipper!
            .getClip(const Size(100, 100))
            .height /
        100;
    await tester.pump(const Duration(milliseconds: 90));
    final a = fraction();
    expect(a, greaterThan(0));
    expect(a, lessThan(.20));
    current = state('Sending photo', 50);
    await tester.pump(const Duration(milliseconds: 90));
    await tester.pump();
    final b = fraction();
    expect(b, greaterThanOrEqualTo(a));
    expect(b, lessThanOrEqualTo(.20));
    await tester.pump(const Duration(milliseconds: 90));
    final c = fraction();
    expect(c, greaterThan(b));
    expect(c, lessThan(.50));
    await tester.pump(const Duration(milliseconds: 180));
    await tester.pump();
    expect(fraction(), closeTo(.5, .001));
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('Done'), findsNothing);
    current = state('Waiting for the frame', 99);
    await tester.pump(const Duration(milliseconds: 180));
    await tester.pump();
    expect(find.text('Confirming transfer'), findsOneWidget);
    expect(find.text('Done'), findsNothing);
    current =
        state('Your frame is refreshing.', 100, busy: false, accepted: true);
    await tester.pump(const Duration(milliseconds: 180));
    await tester.pumpAndSettle();
    expect(fraction(), 1);
    expect(find.text('Done'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final reducedMotion in [false, true]) {
    testWidgets(
        'transfer progress, retry and acceptance (reduced motion=$reducedMotion)',
        (tester) async {
      final png = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
      var current = state('Tap the NFC corner of your frame', -1);
      var sends = 0;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge, (call) async {
        if (call.method == 'send') sends++;
        if (call.method == 'settings') return {'hardware': 'skipper'};
        return current;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(app.bridge, null));
      await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(disableAnimations: reducedMotion),
              child: child!),
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                              builder: (_) => app.Review(png, 'Review photo',
                                  hardware: 'skipper'))),
                      child: const Text('Open'))))));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send to frame'));
      await tester.pump();
      expect(find.text('Stop transfer'), findsOneWidget);
      expect(find.textContaining('Hold the back'), findsOneWidget);
      Future<void> poll(Map<String, Object> next) async {
        current = next;
        await tester.pump(const Duration(milliseconds: 180));
        await tester.pump();
      }

      double fraction() {
        final clip = tester
            .widget<ClipRect>(find.byKey(const ValueKey('transferReveal')));
        return clip.clipper!.getClip(const Size(100, 100)).height / 100;
      }

      await poll(state('Sending photo', 25));
      expect(fraction(), lessThanOrEqualTo(.25));
      await tester.pump(const Duration(milliseconds: 120));
      if (!reducedMotion) {
        expect(fraction(), greaterThan(0));
        expect(fraction(), lessThan(.25));
      } else {
        expect(fraction(), closeTo(.25, .001));
      }
      await tester.pump(const Duration(milliseconds: 120));
      expect(fraction(), closeTo(.25, .001));
      await poll(state('Sending photo', 25));
      expect(fraction(), closeTo(.25, .001));
      await poll(
          state('Connection lost. Move closer and retry.', -1, busy: false));
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
      expect(fraction(), closeTo(.25, .001));
      current = state('Tap the NFC corner of your frame', -1);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(sends, 2);
      expect(fraction(), 0);
      await poll(state('Waiting for the frame', 99));
      expect(find.text('Confirming transfer'), findsOneWidget);
      expect(find.text('Done'), findsNothing);
      await poll(
          state('Your frame is refreshing.', 100, busy: false, accepted: true));
      // Done must work without waiting for the completion animation.
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
    });
  }
}
