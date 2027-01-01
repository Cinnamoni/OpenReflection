// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main() {
  testWidgets(
      'Library keeps ordered selections through search and cancellation',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final reads = <String>[];
    bool unavailable = true;
    messenger.setMockMethodCallHandler(app.bridge, (call) async {
      switch (call.method) {
        case 'libraryIndex':
          return jsonEncode({
            'tags': {},
            'photos': [
              {'kind': 'favorite', 'id': 'a', 'date': 1000, 'album': 'Lake'},
              {'kind': 'sent', 'id': 'b', 'date': 2000, 'album': 'Hill'},
            ]
          });
        case 'projects':
          return [];
        case 'thumb':
          return onePixelPng();
        case 'libraryProof':
          reads.add(call.arguments['id'] as String);
          return unavailable ? null : onePixelPng();
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(app.bridge, null));
    await tester.pumpWidget(MaterialApp(
        theme: app.studioTheme(Brightness.light),
        home: const app.LayoutEditor(conserveMotion: true)));
    Finder by(String id) => find.byKey(ValueKey(id));
    await tester.tap(by('collage-library'));
    await tester.pumpAndSettle();
    await tester.tap(by('collage-source-sent-b'));
    await tester.pumpAndSettle();
    final confirm = by('collage-library-confirm');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'Lake');
    await tester.pumpAndSettle();
    expect(by('collage-source-sent-b'), findsNothing);
    await tester.tap(by('collage-source-favorite-a'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    expect(reads, isEmpty);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(reads, isEmpty);
    expect(by('collage-library'), findsOneWidget);
    await tester.tap(by('collage-library'));
    await tester.pumpAndSettle();
    for (final id in ['favorite-a', 'sent-b']) {
      await tester.tap(by('collage-source-$id'));
      await tester.pumpAndSettle();
    }
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(reads, ['a']);
    expect(by('collage-library'), findsOneWidget);
    unavailable = false;
    reads.clear();
    await tester.tap(by('collage-library'));
    await tester.pumpAndSettle();
    for (final id in ['favorite-a', 'sent-b']) {
      await tester.tap(by('collage-source-$id'));
      await tester.pumpAndSettle();
    }
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    // Image codecs complete on the engine's IO thread.
    final open = find.text(app.tr('Open in editor'));
    for (int i = 0; i < 100 && open.evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    expect(reads, ['a', 'b']);
    expect(open, findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('Windows wraps layout and paper choices without moving the board',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(MaterialApp(
        theme: app.studioTheme(Brightness.light),
        home: const app.LayoutEditor(conserveMotion: true)));
    final board = find.byKey(const Key('collage-board'));
    final before = tester.getRect(board);
    expect(find.byType(GridView), findsOneWidget);
    expect(tester.getTopLeft(find.text('Scatter')).dy,
        greaterThan(tester.getTopLeft(find.text('Grid')).dy));
    await tester.tap(find.text('Paper'));
    await tester.pumpAndSettle();
    expect(find.text('Cork'), findsOneWidget);
    expect(tester.getRect(board), before);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
