// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main() {
  for (final skip in [false, true]) {
    testWidgets('Home stays mounted through ${skip ? "Skip" : "startup fade"}', (tester) async {
      await tester.runAsync(app.loadLanguagePacks);
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge, (call) async {
        switch (call.method) {
          case 'claimLaunchAnimation':
            return true;
          case 'catalog':
            return {'advanced': false};
          case 'settings':
            return {'hardware': 'skipper', 'animationMode': 'Full', 'highContrast': skip};
          case 'list':
          case 'projects':
            return [];
          default:
            return null;
        }
      });
      addTearDown(() => messenger.setMockMethodCallHandler(app.bridge, null));
      await tester.pumpWidget(const MaterialApp(home: app.Studio()));
      await tester.pump();
      await tester.pump();
      final surface = find.byKey(const ValueKey('studio-home-surface'));
      final splash = find.byKey(const ValueKey('startup-backdrop'));
      expect(splash, findsOneWidget);
      final home = tester.element(surface);
      if (skip) {
        await tester.tap(find.byKey(const ValueKey('startup-flight')));
      } else {
        await tester.pump(app.StartupMosaicTimeline.duration - const Duration(milliseconds: 80));
        expect(splash, findsOneWidget);
        expect(tester.element(surface), same(home));
        await tester.pump(const Duration(milliseconds: 81));
      }
      await tester.pump();
      expect(splash, findsNothing);
      expect(tester.element(surface), same(home));
      if (skip) {
        // On the first frame the inverted label must already have its fill.
        final tab = find.byKey(const ValueKey('home-favourites'));
        await tester.ensureVisible(tab);
        await tester.pump();
        await tester.tap(tab);
        await tester.pump();
        final indicator = find.descendant(
          of: find.byKey(const ValueKey('home-library-tabs')),
          matching: find.byType(AnimatedPositionedDirectional),
        );
        expect(tester.getCenter(indicator).dx, closeTo(tester.getCenter(tab).dx, 0.1));
      }
      await tester.pumpWidget(const SizedBox.shrink());
      app.contrastMode.value = false;
    });
  }
}
