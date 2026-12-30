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
            return <String, dynamic>{};
          case 'settings':
            return {'hardware': 'skipper', 'animationMode': 'Full'};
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
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
