// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main() {
  final f = HomeRefinementFixture();
  final tile = find.byKey(const ValueKey('home-open-project-a'));
  final actions = ['Open', 'Rename', 'Set album', 'Favourite', 'Duplicate', 'Delete'];
  Finder action(String label) =>
      find.widgetWithText(PopupMenuItem<String>, label);

  testWidgets('Windows Recent keeps the project context menu across resize',
      (tester) async {
    f.size(tester, const Size(1280, 960));
    f.mock(animationMode: 'Off');
    app.main();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('windows-home-size')), findsOneWidget);

    Future<void> showFromMouse() async {
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      expect(tile.hitTestable(), findsOneWidget);
      await tester.tap(tile, buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      for (final label in actions) {
        expect(action(label), findsOneWidget);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(action('Rename'), findsNothing);
    }

    await showFromMouse();

    // Resize below the desktop-wide breakpoint at 125% simulated DPI.
    // The compact horizontal shelf still hosts the same Windows commands.
    tester.view.devicePixelRatio = 1.25;
    tester.view.physicalSize = const Size(1062.5, 1200);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('windows-home-size')), findsNothing);
    await showFromMouse();

    // Keyboard Menu on the actual artwork's focused primary action.
    final artwork = find.descendant(of: tile, matching: find.byType(ColoredBox)).first;
    final artworkFocus = Focus.of(tester.element(artwork));
    artworkFocus.requestFocus();
    await tester.pump();
    expect(artworkFocus.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.pumpAndSettle();
    for (final label in actions) {
      expect(action(label), findsOneWidget);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    // High text scaling may also select the compact layout.
    tester.view.physicalSize = const Size(875, 1500);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('windows-home-size')), findsNothing);
    await showFromMouse();

    expect(f.calls.where((call) => const {
      'openProject', 'render', 'draft', 'saveProject', 'removeProject',
      'projectTags', 'duplicateProject'
    }.contains(call.method)), isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('Android Recent does not acquire desktop project context menu',
      (tester) async {
    f.size(tester, const Size(393, 851));
    f.mock(animationMode: 'Off');
    app.main();
    await tester.pumpAndSettle();
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile, buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    expect(action('Rename'), findsNothing);
    final menu = find.byKey(const ValueKey('home-project-actions-a'));
    expect(menu, findsOneWidget);
    expect(tester.getSize(menu).height, greaterThanOrEqualTo(48));
    expect(f.calls.where((call) => const {
      'openProject', 'render', 'draft', 'saveProject', 'removeProject'
    }.contains(call.method)), isEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
