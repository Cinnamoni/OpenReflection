// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  final flight = find.byKey(const ValueKey('startup-flight'));
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  int claims = 0;
  FutureOr<Object?> Function()? claim;
  void mock() {
    claims = 0;
    messenger.setMockMethodCallHandler(app.bridge, (call) async {
      switch (call.method) {
        case 'claimLaunchAnimation':
          claims++;
          return await (claim?.call() ?? (claims == 1));
        case 'catalog':
          return {
            'Profile': ['Default'],
            'Color': ['Off', 'Standard'],
            'defaultColor': 1,
            'Dither': ['Profile default'],
            'Texture': ['Off'],
            'Filter': ['Natural'],
            'Mono': ['Profile default']
          };
        case 'settings':
          return {'hardware': 'skipper', 'presets': '{}', 'appearance': 'Dark'};
        case 'projects':
          return [];
      }
      return null;
    });
  }

  Widget root({bool reducedMotion = false}) => MaterialApp(
      theme: app.studioTheme(Brightness.dark),
      builder: (context, child) => MediaQuery(
          data:
              MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
          child: child!),
      home: const app.Studio());
  setUp(() {
    claim = null;
    mock();
  });
  tearDown(() => messenger.setMockMethodCallHandler(app.bridge, null));

  test('Mosaic has one hero pixel, then all unique cells before the wordmark',
      () {
    final timeline = app.StartupMosaicTimeline.pixelOrder;
    expect(timeline.length, app.StartupMosaicTimeline.pixelCount);
    expect(timeline.toSet().length, timeline.length);
    expect(timeline.every((p) => p >= 0 && p < timeline.length), isTrue);
    expect(app.StartupMosaicTimeline.settledPixelsAt(0), 0);
    expect(app.StartupMosaicTimeline.settledPixelsAt(1360), 1);
    expect(app.StartupMosaicTimeline.settledPixelsAt(1550), 1);
    expect(app.StartupMosaicTimeline.departureAt(1), greaterThan(1360));
    for (var i = 1; i < timeline.length; i++) {
      final at = app.StartupMosaicTimeline.arrivalAt(i);
      expect(at, greaterThan(app.StartupMosaicTimeline.arrivalAt(i - 1)));
      expect(app.StartupMosaicTimeline.settledPixelsAt(at - .01), i);
      expect(app.StartupMosaicTimeline.settledPixelsAt(at), i + 1);
      expect(app.StartupMosaicTimeline.wordmarkOpacityAt(at - .01), 0);
    }
    expect(
        app.StartupMosaicTimeline.settledPixelsAt(
            app.StartupMosaicTimeline.lastPixelAt),
        timeline.length);
    expect(
        app.StartupMosaicTimeline.wordmarkOpacityAt(
            app.StartupMosaicTimeline.lastPixelAt),
        0);
    expect(
        app.StartupMosaicTimeline.wordmarkOpacityAt(
            app.StartupMosaicTimeline.lastPixelAt + 220),
        1);
  });
  test('Wingbeats are rapid, smooth, bounded and differ across the swarm', () {
    const hero = app.StartupMosaicTimeline.heroWingHertz;
    expect(hero, greaterThanOrEqualTo(8.0));
    expect(app.StartupMosaicTimeline.wingFoldAt(0, hero), closeTo(0, 1e-9));
    expect(app.StartupMosaicTimeline.wingFoldAt(500 / hero, hero),
        closeTo(1.28, 1e-9));
    expect(app.StartupMosaicTimeline.wingFoldAt(1000 / hero, hero),
        closeTo(0, 1e-9));
    final frequencies = List.generate(
        20, (i) => app.StartupMosaicTimeline.swarmWingHertz(i + 1));
    expect(frequencies.toSet().length, greaterThan(15));
    expect(frequencies.every((hz) => hz >= 8.8 && hz <= 11.2), isTrue);
    for (final hz in frequencies) {
      for (var ms = 0; ms < 1000; ms += 5) {
        expect(
            app.StartupMosaicTimeline.wingFoldAt(ms.toDouble(), hz,
                amplitude: 1.34),
            inInclusiveRange(0, 1.34));
      }
    }
  });
  test(
      'Organic flights use all directions, irregular arrivals and shuffled cells',
      () {
    const timeline = app.StartupMosaicTimeline.pixelCount;
    final angles = <int>{};
    final gaps = <int>{};
    final cells = app.StartupMosaicTimeline.pixelOrder;
    var nonAdjacent = 0;
    for (var seq = 1; seq < timeline; seq++) {
      final plan = app.StartupMosaicTimeline.planAt(seq);
      angles.add((plan.angle / (3.141592653589793 / 2)).floor());
      final arrival = app.StartupMosaicTimeline.arrivalAt(seq);
      final depart = app.StartupMosaicTimeline.departureAt(seq);
      expect(depart,
          greaterThanOrEqualTo(app.StartupMosaicTimeline.firstPixelAt + 170));
      expect(arrival - depart, inInclusiveRange(400, 640.01));
      expect(plan.bendA.abs(), greaterThan(.12));
      expect(plan.phase, inInclusiveRange(0, 6.284));
      if (seq > 1) {
        gaps.add(
            (arrival - app.StartupMosaicTimeline.arrivalAt(seq - 1)).round());
        if ((cells[seq] - cells[seq - 1]).abs() > 1) nonAdjacent++;
      }
    }
    expect(angles.length, 4);
    expect(gaps.length, greaterThan(8));
    expect(nonAdjacent, greaterThan(60));
  });
  test('The completed logo holds before the startup screen fades', () {
    const t = app.StartupMosaicTimeline.duration;
    const settled = app.StartupMosaicTimeline.lastPixelAt +
        app.StartupMosaicTimeline.logoSettle;
    expect(app.StartupMosaicTimeline.wordmarkOpacityAt(settled), 1);
    expect(app.StartupMosaicTimeline.fadeStartsAt - settled, greaterThan(1200));
    expect(app.StartupMosaicTimeline.screenOpacityAt(settled), 1);
    expect(app.StartupMosaicTimeline.screenOpacityAt(4800), 1);
    expect(app.StartupMosaicTimeline.screenOpacityAt(5140), closeTo(.5, .001));
    expect(app.StartupMosaicTimeline.screenOpacityAt(t.inMilliseconds.toDouble()), 0);
  });

  testWidgets('Cold launch holds the logo on an opaque backdrop before fading into Home',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(root());
    await tester.pump();
    expect(claims, 1);
    expect(flight, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 380));
    expect(flight, findsOneWidget);
    final backdrop = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey('startup-backdrop')));
    final gradient = (backdrop.decoration as BoxDecoration).gradient!;
    expect(gradient.colors.every((color) => color.alpha == 255), isTrue);
    expect(find.text('Choose photo').hitTestable(), findsNothing);
    await tester.pump(const Duration(milliseconds: 3420));
    expect(flight, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(flight, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(flight, findsNothing);
    expect(find.byKey(const ValueKey('home-dashboard')), findsOneWidget);
    expect(find.text('Choose photo').hitTestable(), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(flight, findsNothing);
    expect(claims, 1);
  });

  testWidgets('Startup Skip dissolves together with the backdrop, leaving no floating control',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(root());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 4700));
    double visibleOpacity(Finder target) => tester.widgetList<FadeTransition>(
        find.ancestor(of:target,matching:find.byType(FadeTransition)))
        .fold(1.0,(value,fade)=>value*fade.opacity.value);
    final backdrop=find.byKey(const ValueKey('startup-backdrop'));
    expect(visibleOpacity(backdrop),1);
    expect(visibleOpacity(flight),1);
    expect(flight.hitTestable(),findsOneWidget);
    await tester.pump(const Duration(milliseconds:440));
    expect(visibleOpacity(backdrop),closeTo(.5,.02));
    expect(visibleOpacity(flight),closeTo(visibleOpacity(backdrop),.01));
    expect(flight.hitTestable(),findsNothing);
    expect(find.text('Choose photo').hitTestable(),findsOneWidget);
    await tester.pump(const Duration(milliseconds:210));
    await tester.pumpAndSettle();
    expect(flight,findsNothing);
    expect(backdrop,findsNothing);
  });

  testWidgets('Keyboard focus stays on Skip until the opaque startup hands off to Home',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(root());
    await tester.pump();
    await tester.pump(const Duration(milliseconds:900));
    expect(flight,findsOneWidget);
    bool focusedSkip(){
      final ctx=FocusManager.instance.primaryFocus?.context;
      bool skip=false;
      ctx?.visitAncestorElements((element){
        if(element.widget.key==const ValueKey('startup-flight')){skip=true;return false;}
        return true;
      });
      return skip;
    }
    for(int i=0;i<3;i++){
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);await tester.pump();
      expect(focusedSkip(),isTrue,reason:'Covered Home controls cannot take keyboard focus');
    }
    // Keyboard activation of the only visible control still skips immediately.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
    expect(flight,findsNothing);
    expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);await tester.pump();
    expect(FocusManager.instance.primaryFocus?.context,isNotNull);
    expect(focusedSkip(),isFalse);
  });

  testWidgets('Interrupting the intro to switch apps skips it on resume',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(root());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(flight, findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(
        flight, findsOneWidget); // transient startup focus changes are harmless
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(flight, findsNothing);
    expect(claims, 1);
    // Simulate a replacement widget/engine with a native process claim
    // already consumed; no second animation should play.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pumpWidget(root());
    await tester.pumpAndSettle();
    expect(claims, 2);
    expect(flight, findsNothing);
  });

  testWidgets('Initial inactive focus defers rather than shortens cold launch',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpWidget(root());
    await tester.pump();
    expect(claims, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(flight, findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(flight, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 4800));
    await tester.pumpAndSettle();
    expect(flight, findsNothing);
  });

  testWidgets('Warm or restored task declines the animation immediately',
      (tester) async {
    claim = () => false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(root());
    await tester.pumpAndSettle();
    expect(claims, 1);
    expect(flight, findsNothing);
    expect(find.byKey(const ValueKey('home-dashboard')), findsOneWidget);
  });

  testWidgets('Disabled startup preference avoids flight, and re-enabled preference allows next cold launch',
      (tester) async {
    var enabled=false;
    claim=()=>enabled;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(root());
    await tester.pump();
    expect(flight,findsNothing);
    expect(find.text('Choose photo').hitTestable(),findsOneWidget);
    await tester.pump(const Duration(milliseconds:500));
    expect(flight,findsNothing);
    await tester.pumpWidget(const SizedBox());await tester.pump();
    enabled=true;
    await tester.pumpWidget(root());await tester.pump();
    expect(claims,2);
    expect(flight,findsOneWidget);
    await tester.tap(flight);await tester.pumpAndSettle();
    expect(flight,findsNothing);
  });

  testWidgets('Reduced motion consumes the claim without displaying the intro',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(root(reducedMotion: true));
    await tester.pumpAndSettle();
    expect(claims, 1);
    expect(flight, findsNothing);
  });

  testWidgets('Tap skips immediately and foreground return cannot replay',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(root());
    await tester.pump();
    expect(flight, findsOneWidget);
    await tester.tap(flight);
    await tester.pumpAndSettle();
    expect(flight, findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(flight, findsNothing);
    expect(claims, 1);
  });
}
