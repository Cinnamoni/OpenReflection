// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main() {
  final fixture = HomeRefinementFixture();
  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  Finder by(String id) => find.byKey(ValueKey('windows-$id'));
  for (final pro in [false, true]) {
    testWidgets(
        'Editor controls keep their bounds through Undo and Redo (Pro=$pro)',
        (tester) async {
      fixture.size(tester, const Size(1440, 960));
      fixture.mock(animationMode: 'Off', proEdit: pro);
      app.main();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));
      await tester.pumpAndSettle();
      await tester.tap(by('section-Adjust'));
      await tester.pumpAndSettle();
      Rect bounds(String id) => tester.getRect(by(id));
      List<Rect> header() {
        final home = bounds('editor-home');
        final rects = <Rect>[];
        for (final id in [
          'editor-home',
          'editor-undo',
          'command-search',
          'auto-preferences',
          'new-tab',
          'editor-redo',
          'editor-tools'
        ]) {
          final rect = bounds(id);
          expect(rect.size, const Size(36, 32), reason: id);
          expect(rect.top, home.top, reason: id);
          expect((tester.widget<IconButton>(by(id)).icon as Icon).size, 18,
              reason: id);
          rects.add(rect);
        }
        return rects;
      }

      final original = header();
      final quick = bounds('mode-quick'), advanced = bounds('mode-pro');
      expect(quick.size, advanced.size);
      expect(quick.top, advanced.top);
      expect(advanced.left - quick.right, 8);
      expect(quick.left, bounds('section-Adjust').left);
      expect(advanced.right, bounds('section-Adjust').right);
      final zoom = bounds('canvas-zoom');
      expect(zoom.left, bounds('zoom-out').right);
      expect(zoom.right, bounds('zoom-in').left);
      for (final id in [
        'zoom-out',
        'zoom-in',
        'filmstrip-toggle',
        'focus-toggle'
      ]) {
        expect(bounds(id).top, zoom.top);
        expect(bounds(id).height, zoom.height);
      }
      bool canRedo() =>
          tester.widget<IconButton>(by('editor-redo')).onPressed != null;
      expect(canRedo(), isFalse);
      await tester.tap(find.byTooltip('Brightness +1'));
      await tester.pumpAndSettle();
      expect(header(), original);
      await tester.tap(by('editor-undo'));
      await tester.pumpAndSettle();
      expect(canRedo(), isTrue);
      expect(header(), original);
      await tester.tap(by('editor-redo'));
      await tester.pumpAndSettle();
      expect(canRedo(), isFalse);
      expect(header(), original);
      if (!pro) {
        await tester.tap(by('section-Looks'));
        await tester.pumpAndSettle();
        final first = bounds('editor-choice-Profile');
        for (final choice in ['Profile', 'Color', 'Dither']) {
          final selector = bounds('editor-choice-$choice');
          final browse = bounds('browse-$choice');
          expect(selector.left, first.left);
          expect(selector.right, first.right);
          expect(browse.left - selector.right, 8);
          expect(browse.center.dy, selector.center.dy);
        }
      }
      for (final width in [1080.0, 960.0, 959.0, 760.0]) {
        tester.view.physicalSize = Size(width, 800);
        await tester.pumpAndSettle();
        header();
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }, variant: windows);
  }
}
