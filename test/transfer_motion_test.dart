import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'motion_frames.dart';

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
    expect(phase('Transfer stopped', busy: false), app.TransferPhase.stopped);
    expect(phase('Your frame is refreshing.', busy: false, accepted: true),
        app.TransferPhase.accepted);
  });

  test(
      'bar represents only reported data; COMMIT is distinct from acceptance',
      () {
    for (final p in [0, 25, 50, 75, 99]) {
      expect(app.transferRevealTarget(app.TransferPhase.sending, p), p / 100);
    }
    expect(app.transferRevealTarget(app.TransferPhase.tap, -1), 0);
    expect(app.transferRevealTarget(app.TransferPhase.confirming, 99), 1);
    expect(app.transferRevealTarget(app.TransferPhase.accepted, 100), 1);
  });

  testWidgets(
      'idle review has no redundant instructions; primary and stop actions are distinct',
      (tester) async {
    final png = onePixelPng();
    final send = Completer<Map<String, Object>>(),
        stop = Completer<Map<String, Object>>();
    int sends = 0, stops = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge, (call) async {
      if (call.method == 'send') {
        sends++;
        return sends == 1
            ? send.future
            : state('Tap the NFC corner of your frame', -1);
      }
      if (call.method == 'stop') {
        stops++;
        return stop.future;
      }
      return state('Tap the NFC corner of your frame', -1);
    });
    addTearDown(() => messenger.setMockMethodCallHandler(app.bridge, null));
    await tester.pumpWidget(MaterialApp(
        home: app.Review(png, 'Review photo',
            hardware: 'skipper', summary: const Text('Image settings'))));
    await tester.pumpAndSettle();
    final art = find.byKey(const ValueKey('transfer-artwork'));
    final rect = tester.getRect(art);
    final provider = tester.widget<Image>(art).image;
    expect(find.text('Start sending, then tap the frame.'), findsNothing);
    expect(find.byKey(const ValueKey('transfer-status')), findsNothing);
    expect(find.text('Image settings'), findsOneWidget);
    final primary = find.byKey(const ValueKey('transfer-primary'));
    final active = find.byKey(const ValueKey('transfer-stop'));
    expect(tester.widget<FilledButton>(primary).onPressed, isNotNull);
    await tester.tap(primary);
    await tester.pump();
    expect(sends, 1);
    expect(tester.widget<OutlinedButton>(active).onPressed, isNull);
    expect(find.descendant(of: active, matching: find.text('Preparing…')),
        findsOneWidget);
    send.complete(state('Tap the NFC corner of your frame', -1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(
        find.text(
            'Hold the back of your phone against the NFC mark until the app confirms the tap.'),
        findsOneWidget);
    expect(tester.widget<OutlinedButton>(active).onPressed, isNotNull);
    expect(find.text('Image settings'), findsNothing);
    expect(tester.getRect(art), rect);
    expect(tester.widget<Image>(art).image, same(provider));
    expect(find.byType(ColorFiltered), findsNothing);
    await tester.tap(active);
    await tester.pump();
    expect(stops, 1);
    expect(find.text('Stopping…'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(active).onPressed, isNull);
    stop.complete(state('Transfer stopped', -1, busy: false));
    await tester.pumpAndSettle();
    expect(find.text('Transfer stopped'), findsOneWidget);
    expect(
        find.text('Check Bluetooth and NFC, then send again with a fresh tap.'),
        findsNothing);
    expect(find.text('Send again'), findsOneWidget);
    expect(tester.getRect(art), rect);
    expect(tester.widget<Image>(art).image, same(provider));
    expect(find.byType(ColorFiltered), findsNothing);
    expect(find.byKey(const ValueKey('transfer-artwork')), findsOneWidget);
    expect(tester.widget<FilledButton>(primary).onPressed, isNotNull);
    await tester.tap(primary);
    await tester.pump();
    expect(sends, 2);
    expect(find.text('Stop transfer'), findsOneWidget);
  });

  testWidgets('NFC arms only after the tap instruction has been drawn',
      (tester) async {
    final calls = <String>[];
    final send = Completer<Map<String, Object>>();
    var permissionGranted = false;
    var armed = false;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge, (call) async {
      calls.add(call.method);
      if (call.method == 'send') return send.future;
      if (call.method == 'stop') {
        return state('Transfer stopped', -1, busy: false);
      }
      if (call.method == 'armNfc') {
        expect(find.text(
            'Hold the back of your phone against the NFC mark until the app confirms the tap.'),
            findsOneWidget);
        armed = true;
      }
      return {
        ...state(permissionGranted
            ? 'Tap the NFC corner of your frame'
            : 'Allow nearby devices', -1),
        'nfcArmed': armed,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(app.bridge, null));
    await tester.pumpWidget(MaterialApp(
        home: app.Review(onePixelPng(), 'Review photo', hardware: 'skipper')));
    await tester.pumpAndSettle();
    expect(calls, isNot(contains('armNfc')));
    await tester.tap(find.byKey(const ValueKey('transfer-primary')));
    await tester.pump();
    expect(calls, ['send']);
    send.complete({...state('Allow nearby devices', -1), 'nfcArmed': false});
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    expect(calls, isNot(contains('armNfc')));
    permissionGranted = true;
    await tester.pump(const Duration(milliseconds: 180));
    await tester.pump();
    await tester.pump();
    expect(armed, isTrue);
    await tester.pump(const Duration(milliseconds: 180));
    expect(calls.where((method) => method == 'armNfc'), hasLength(1));
    await tester.tap(find.byKey(const ValueKey('transfer-stop')));
    await tester.pumpAndSettle();
    expect(calls.last, 'stop');
  });

  testWidgets(
      'review controls fit a small phone with large text and reduced motion',
      (tester) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png = onePixelPng();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,
        (call) async => state('Tap the NFC corner of your frame', -1));
    addTearDown(() => messenger.setMockMethodCallHandler(app.bridge, null));
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.8),
                disableAnimations: true),
            child: child!),
        home: app.Review(png, 'Review photo', hardware: 'skipper')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('transfer-status')), findsNothing);
    expect(find.text('Send to Skipper'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('transfer-primary')));
    await tester.pump();
    expect(find.text('Stop transfer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Review shares the prepared image explicitly without starting or recording a transfer',(tester) async {
    final png=onePixelPng();
    final messages=<String>[];
    final share=Completer<bool>();
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      messages.add(call.method);
      if(call.method=='sharePhoto'){
        expect(call.arguments,false);return share.future;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    var changes=0;
    await tester.pumpWidget(MaterialApp(home:app.Review(png,'Review photo',
      hardware:'skipper',extra:false,onLibraryChanged:()=>changes++)));
    await tester.pumpAndSettle();
    final primary=find.byKey(const ValueKey('transfer-primary'));
    final shareButton=find.byKey(const ValueKey('transfer-share'));
    expect(shareButton,findsOneWidget);
    await tester.tap(shareButton);await tester.pump();
    expect(messages,['sharePhoto']);
    expect(tester.widget<FilledButton>(primary).onPressed,isNull);
    share.complete(true);await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(primary).onPressed,isNotNull);
    expect(find.text('Send to Skipper'),findsOneWidget);
    expect(find.text('Photo sent'),findsNothing);
    expect(changes,0);
    expect(tester.takeException(),isNull);
  });

  for(final hardware in <String?>['other',null]){
    testWidgets('Other mode shares only after a tap even with autoStart (hardware: $hardware)',(tester)async{
      final png=onePixelPng();
      final calls=<String>[];
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        if(call.method=='settings')return {'hardware':'other'};
        if(call.method=='sharePhoto'){expect(call.arguments,true);return true;}
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      await tester.pumpWidget(MaterialApp(home:app.Review(png,'Review photo',
        hardware:hardware,autoStart:true)));
      await tester.pumpAndSettle();
      expect(find.text('Share image'),findsOneWidget);
      expect(find.byKey(const ValueKey('transfer-share')),findsNothing);
      expect(calls,isNot(contains('send')));expect(calls,isNot(contains('sharePhoto')));
      await tester.tap(find.byKey(const ValueKey('transfer-primary')));await tester.pumpAndSettle();
      expect(calls.where((m)=>m=='sharePhoto').length,1);
      expect(calls,isNot(contains('send')));
      expect(find.text('Share image'),findsOneWidget);
      expect(find.text('Done'),findsNothing);
      expect(tester.takeException(),isNull);
    });
  }

  testWidgets('smoothly retargets acknowledged progress without overshoot',
      (tester) async {
    final png = onePixelPng();
    var current = state('Sending photo', 20);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge, (call) async => current);
    addTearDown(() => messenger.setMockMethodCallHandler(app.bridge, null));
    await tester.pumpWidget(MaterialApp(
        home: app.Review(png, 'Review photo', hardware: 'skipper')));
    await tester.pumpAndSettle();
    final art = find.byKey(const ValueKey('transfer-artwork'));
    final artBounds = tester.getRect(art);
    final room = find.byKey(const ValueKey('operation-room'));
    expect(tester.widget<AnimatedOpacity>(room).opacity, 0);
    Rect dock() => tester.getRect(find.byKey(const ValueKey('gallery-transfer-dock')));
    final ready = dock();
    final primary = tester.getRect(find.byKey(const ValueKey('transfer-primary')));
    final message = tester.getRect(find.text('Final render ready'));
    expect(primary.top - message.bottom, inInclusiveRange(0.0, 16.0));
    await tester.tap(find.text('Send to Skipper'));
    await tester.pump();
    final sending = dock();
    expect(sending.bottomLeft, ready.bottomLeft);
    expect(sending.bottomRight, ready.bottomRight);
    expect(tester.getRect(find.byKey(const ValueKey('transfer-stop'))), primary);
    double fraction() => tester.widget<app.OperationProgressBar>(
        find.byType(app.OperationProgressBar)).progress.value;
    final counter = find.byKey(const ValueKey('transfer-percent'));
    int displayed() => int.parse(tester.widget<Text>(counter).data!.replaceAll('%', ''));
    expect(displayed(), 0);
    final counterWidth = tester.getSize(counter).width;
    await tester.pump(const Duration(milliseconds: 90));
    final a = fraction();
    expect(a, greaterThan(0));
    expect(a, lessThan(.20));
    expect(displayed(), (a * 100 + 1e-9).floor());
    expect(displayed(), lessThan(20));
    current = state('Sending photo', 50);
    await tester.pump(const Duration(milliseconds: 90));
    await tester.pump();
    final b = fraction();
    expect(b, greaterThanOrEqualTo(a));
    expect(b, lessThanOrEqualTo(.20));
    expect(displayed(), (b * 100 + 1e-9).floor());
    await tester.pump(const Duration(milliseconds: 90));
    final c = fraction();
    expect(c, greaterThan(b));
    expect(c, lessThan(.50));
    expect(displayed(), (c * 100 + 1e-9).floor());
    expect(tester.getSize(counter).width, counterWidth);
    await pumpMotion(tester, 800);
    await tester.pump();
    expect(fraction(), closeTo(.5, .001));
    expect(tester.widget<AnimatedOpacity>(room).opacity, 1);
    expect(find.text('50%'), findsOneWidget);
    expect(tester.getRect(art), artBounds);
    expect(dock(), sending);
    expect(find.byType(ColorFiltered), findsNothing);
    expect(find.text('Done'), findsNothing);
    current = state('Sending photo', 100);
    await tester.pump(const Duration(milliseconds: 180));
    await tester.pump();
    expect(find.text('100%'), findsNothing);
    expect(displayed(), lessThan(99));
    await pumpMotion(tester, 900);
    await tester.pump();
    expect(find.text('100%'), findsNothing);
    expect(find.text('99%'), findsOneWidget);
    expect(find.text('Done'), findsNothing);
    current = state('Waiting for the frame', 99);
    await tester.pump(const Duration(milliseconds: 180));
    await tester.pump();
    expect(find.text('Finishing transfer'), findsOneWidget);
    expect(find.text('Done'), findsNothing);
    current =
        state('Your frame is refreshing.', 100, busy: false, accepted: true);
    await tester.pump(const Duration(milliseconds: 180));
    await tester.pumpAndSettle();
    expect(find.byType(app.OperationProgressBar), findsNothing);
    expect(tester.widget<AnimatedOpacity>(room).opacity, 0);
    expect(tester.getRect(art), artBounds);
    expect(dock().bottomLeft, ready.bottomLeft);
    expect(dock().bottomRight, ready.bottomRight);
    expect(tester.getRect(find.byKey(const ValueKey('transfer-primary'))), primary);
    expect(find.text('Done'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final reducedMotion in [false, true]) {
    testWidgets(
        'transfer progress, retry and acceptance (reduced motion=$reducedMotion)',
        (tester) async {
      final png = onePixelPng();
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
      await tester.tap(find.text('Send to Skipper'));
      await tester.pump();
      expect(find.text('Stop transfer'), findsOneWidget);
      expect(find.textContaining('Hold the back'), findsOneWidget);
      Future<void> poll(Map<String, Object> next) async {
        current = next;
        await tester.pump(const Duration(milliseconds: 180));
        await tester.pump();
      }

      double fraction() => tester.widget<app.OperationProgressBar>(
          find.byType(app.OperationProgressBar)).progress.value;

      await poll(state('Sending photo', 25));
      expect(fraction(), lessThanOrEqualTo(.25));
      await pumpMotion(tester, 120);
      if (!reducedMotion) {
        expect(fraction(), greaterThan(0));
        expect(fraction(), lessThan(.25));
      } else {
        expect(fraction(), closeTo(.25, .001));
      }
      await pumpMotion(tester, 300);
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
      expect(find.byType(app.OperationProgressBar), findsNothing);
      await poll(state('Waiting for the frame', 99));
      expect(find.text('Finishing transfer'), findsOneWidget);
      expect(find.text('Done'), findsNothing);
      await poll(
          state('Your frame is refreshing.', 100, busy: false, accepted: true));
      // Done must work without waiting for the completion animation.
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
    });
  }
  for (final appearance in ['Light', 'OLED']) {
    testWidgets('landscape Ringlet auto-send, $appearance, with reduced motion',
        (tester) async {
      tester.view.physicalSize = const Size(740, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      app.appearance.value = appearance;
      addTearDown(() => app.appearance.value = 'Dark');
      final png = onePixelPng();
      int sends = 0;
      var current = state('Tap the NFC corner of your frame', -1);
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge, (call) async {
        if (call.method == 'send') sends++;
        if (call.method == 'settings') return {'hardware': 'ringlet'};
        return current;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(app.bridge, null));
      await tester.pumpWidget(MaterialApp(
          theme: app.studioTheme(
              appearance == 'Light' ? Brightness.light : Brightness.dark),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                  disableAnimations: true,
                  textScaler: const TextScaler.linear(1.4)),
              child: child!),
          home: app.Review(png, 'Review photo',
              hardware: 'ringlet', autoStart: true)));
      await tester.pump();
      expect(sends, 1);
      expect(find.text('Ringlet · 10″'), findsOneWidget);
      expect(find.text('Stop transfer'), findsOneWidget);
      final art =
          tester.getRect(find.byKey(const ValueKey('transfer-artwork')));
      final dock =
          tester.getRect(find.byKey(const ValueKey('gallery-transfer-dock')));
      expect(art.right, lessThan(dock.left));
      current = state('Sending photo', 42);
      await tester.pump(const Duration(milliseconds: 180));
      await tester.pump();
      expect(find.text('42%'), findsOneWidget);
      expect(
          tester.getRect(find.byKey(const ValueKey('transfer-artwork'))), art);
      current = state('Waiting for the frame', 99);
      await tester.pump(const Duration(milliseconds: 180));
      await tester.pump();
      expect(find.text('Done'), findsNothing);
      current =
          state('Your frame is refreshing.', 100, busy: false, accepted: true);
      await tester.pump(const Duration(milliseconds: 180));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsOneWidget);
      expect(sends, 1);
      expect(
          tester.getRect(find.byKey(const ValueKey('transfer-artwork'))), art);
      expect(tester.takeException(), isNull);
    });
  }
  for(final conserve in [false,true]){
  testWidgets('Transfer cues NFC then traces the visible frame and glows after acceptance (conserve=$conserve)',(tester)async{
    final png=onePixelPng();
    var current=state('Tap the NFC corner of your frame',0);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async=>current);
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(home:app.Review(png,'Review photo',hardware:'skipper',conserveMotion:conserve)));
    await tester.pumpAndSettle();await tester.tap(find.text('Send to Skipper'));await tester.pump();
    app.NeonFrame light() =>
        tester.widget<app.NeonFrame>(find.byType(app.NeonFrame));
    expect(light().lightweight, conserve);
    expect(light().active, isTrue);
    expect(light().complete, isFalse);
    expect(light().waitingForTap, isTrue);
    expect(light().showTrail, isFalse);
    expect(find.byType(app.OperationMosaic), findsNothing);
    current = state('Sending photo', 10);
    await pumpMotion(tester, 220);
    expect(light().waitingForTap, isFalse);
    expect(light().showTrail, isTrue);
    final progress = tester.widget<app.OperationProgressBar>(
        find.byType(app.OperationProgressBar)).progress;
    final clock = tester.state(find.byType(app.NeonFrame));
    await pumpMotion(tester, 120);
    current = state('Sending photo', 40);
    await pumpMotion(tester, 320);
    expect(tester.state(find.byType(app.NeonFrame)), same(clock));
    expect(progress.value, greaterThan(0));
    current = state('Waiting for the frame', 99);
    await pumpMotion(tester, 320);
    expect(tester.state(find.byType(app.NeonFrame)), same(clock));
    expect(light().complete, isFalse);
    expect(find.text('Finishing transfer'), findsOneWidget);
    current = state('Your frame is refreshing.', 100, busy:false, accepted:true);
    await pumpMotion(tester, 240);
    expect(light().complete, isTrue);
    expect(light().active, isTrue);
    await tester.pumpAndSettle();
    expect(light().active, isFalse);
    expect(progress.value, 1);
    expect(find.text('Done'), findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  }
}

