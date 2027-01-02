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
      expect(by('mode-quick'), findsNothing);
      expect(by('mode-pro'), findsNothing);
      expect(bounds('section-Frame').width, bounds('section-Adjust').width);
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
        final rendering = find.descendant(of: find.byKey(const PageStorageKey('windows-group-Rendering')), matching: find.byType(ListTile)).first;
        await tester.tap(rendering);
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
  for (final language in ['en','ar']) {
    testWidgets('Preview status has priority without growing the Windows toolbar ($language)', (tester) async {
      fixture.size(tester, const Size(1440, 900));
      fixture.mock(code:language,animationMode:'Off',proEdit:true);
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));
      await tester.pumpAndSettle();
      final state=by('canvas-preview-status'),metadata=by('canvas-status-metadata');
      expect(state,findsOneWidget);expect(metadata,findsOneWidget);
      expect(tester.widget<Text>(state).data,app.tr('Preview ready'));
      final statusRect=tester.getRect(state),details=tester.getRect(metadata);
      expect(language=='ar'?statusRect.left-details.right:details.left-statusRect.right,greaterThanOrEqualTo(8));
      expect(statusRect.center.dy,closeTo(details.center.dy,1));
      final renders=fixture.calls.where((c)=>c.method=='render').length;
      tester.platformDispatcher.textScaleFactorTestValue=1.25;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize=const Size(960,800);
      await tester.pumpAndSettle();
      expect(state,findsOneWidget);
      expect(tester.widget<Text>(state).data,app.tr('Preview ready'));
      expect(tester.getRect(state).width,greaterThan(0));
      expect(tester.getRect(by('zoom-out')).height,34);
      expect(tester.getRect(by('focus-toggle')).height,34);
      expect(fixture.calls.where((c)=>c.method=='render').length,renders);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }, variant:windows);
  }
  for (final language in ['en','ar']) {
    testWidgets('Windows zoom choices align numeric values and separate pixel presets ($language)', (tester) async {
      fixture.size(tester, const Size(1440, 900));
      fixture.mock(code:language,animationMode:'Off',proEdit:true);
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));
      await tester.pumpAndSettle();
      tester.platformDispatcher.textScaleFactorTestValue=1.25;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      final menu=by('canvas-zoom');
      final menuBounds=tester.getRect(menu);
      final canvasBefore=tester.getRect(by('zoom-out'));
      final renders=fixture.calls.where((c)=>c.method=='render').length;
      await tester.tap(menu);await tester.pumpAndSettle();
      final pixel=by('zoom-value-100%'),relative=by('zoom-value-1.5×');
      expect(pixel,findsOneWidget);expect(relative,findsOneWidget);
      expect(tester.widget<Text>(pixel).textDirection,TextDirection.ltr);
      expect(tester.widget<Text>(relative).textDirection,TextDirection.ltr);
      final pixelRect=tester.getRect(pixel),relativeRect=tester.getRect(relative);
      expect(language=='ar'?pixelRect.right:pixelRect.left,
        closeTo(language=='ar'?relativeRect.right:relativeRect.left,1));
      expect(find.byType(PopupMenuDivider),findsOneWidget);
      expect(tester.widget<CheckedPopupMenuItem<double>>(by('zoom-1.0')).checked,isTrue);
      await tester.tap(by('zoom-1.5'));await tester.pumpAndSettle();
      expect(find.descendant(of:menu,matching:find.text('1.5×')),findsOneWidget);
      expect(tester.getRect(menu),menuBounds);
      expect(tester.getRect(by('zoom-out')),canvasBefore);
      expect(fixture.calls.where((c)=>c.method=='render').length,renders);
      await tester.tap(menu);await tester.pumpAndSettle();
      expect(tester.widget<CheckedPopupMenuItem<double>>(by('zoom-1.5')).checked,isTrue);
      await tester.tap(by('zoom-1.0'));await tester.pumpAndSettle();
      expect(find.descendant(of:menu,matching:find.text('1×')),findsOneWidget);
      expect(fixture.calls.where((c)=>c.method=='render').length,renders);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },variant:windows);
  }
}
