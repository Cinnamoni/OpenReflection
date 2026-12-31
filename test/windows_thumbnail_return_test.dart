// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main() {
  final f = HomeRefinementFixture();
  for (final library in [false, true]) {
    for (final projects in [true, false]) {
      testWidgets(
          'Windows scroll to bottom and back, library=$library projects=$projects',
          (tester) async {
        f.size(tester, const Size(1200, 720));
        const count = 240;
        final held = Completer<Uint8List>();
        final reads = <String>[];
        var slow = false;
        f.messenger.setMockMethodCallHandler(app.bridge, (call) async {
          switch (call.method) {
            case 'claimLaunchAnimation':
              return false;
            case 'catalog':
              return {
                'Profile': ['Default'],
                'Color': ['Off', 'Skipper'],
                'defaultColor': 1,
                'Dither': ['Profile default'],
                'Mono': ['Profile default'],
                'Texture': ['Off'],
                'Filter': ['Natural'],
                'languageCode': 'en',
                'projectTags': '{}'
              };
            case 'settings':
              return {
                'presets': '{}',
                'hardware': 'skipper',
                'animationMode': 'Off'
              };
            case 'projects':
              return [
                if (projects)
                  for (int i = 0; i < count; i++)
                    ['p$i', 1700000000000 - i, null, 100, 10 + i]
              ];
            case 'list':
              return [
                if (!projects)
                  for (int i = 0; i < count; i++) 's$i.e13'
              ];
            case 'libraryIndex':
              return jsonEncode({
                'tags': {},
                'trash': [],
                'photos': [
                  if (!projects)
                    for (int i = 0; i < count; i++)
                      {
                        'kind': 'favorite',
                        'id': 's$i.e13',
                        'date': 1700000000000 - i,
                        'hash': 'saved-$i',
                        'size': 100
                      },
                ]
              });
            case 'homeOriginal':
            case 'projectThumb':
            case 'thumb':
              final id = call.method == 'thumb'
                  ? (call.arguments as Map)['name']
                  : call.arguments;
              reads.add('${call.method}/$id');
              return slow ? held.future : f.png;
          }
          return null;
        });
        app.main();
        await tester.pumpAndSettle();
        if (library) {
          await tester.tap(find.byKey(const ValueKey('windows-home-library')));
          await tester.pumpAndSettle();
        }
        if (!projects) {
          await tester.tap(find.byKey(const ValueKey('home-favourites')));
          await tester.pumpAndSettle();
        }
        final grid = library
            ? find.byWidgetPredicate(
                (w) => w is GridView && w.key == ValueKey(projects ? 0 : 1))
            : find.byKey(ValueKey(
                projects ? 'home-project-gallery' : 'home-saved-gallery'));
        final scroll = tester
            .state<ScrollableState>(find
                .descendant(of: grid, matching: find.byType(Scrollable))
                .first)
            .position;
        final first = find.byKey(ValueKey(library
            ? (projects ? 'record-project/p0' : 'record-favorite/s0.e13')
            : projects
                ? 'home-open-project-p0'
                : 'home-saved-photo-s0.e13'));
        final decoded = find.descendant(
            of: first,
            matching: find
                .byWidgetPredicate((w) => w is RawImage && w.image != null));
        for (int i = 0; i < 40 && decoded.evaluate().isEmpty; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 25)));
          await tester.pump();
        }
        expect(decoded, findsOneWidget);
        expect(scroll.maxScrollExtent, greaterThan(0));
        final warm = reads.toSet();
        slow = true;
        reads.clear();
        try {
          final bottom = scroll.maxScrollExtent;
          for (int i = 1; i <= 12; i++) {
            scroll.jumpTo(bottom * i / 12);
            await tester.pump();
          }
          expect(first, findsNothing);
          scroll.jumpTo(0);
          await tester.pump();
          await tester.pump();
          expect(decoded, findsOneWidget,
              reason: 'First artwork must return before slow reads complete');
          expect(reads.length, inInclusiveRange(1, 2),
              reason: 'Offscreen work must not flood the serial worker');
        } finally {
          held.complete(f.png);
          await tester.pumpAndSettle();
        }
        expect(reads.where((id) => !warm.contains(id)).length,
            lessThanOrEqualTo(2),
            reason: 'Disposed rows must leave the waiting queue');
        scroll.jumpTo(scroll.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(reads.length, greaterThan(2),
            reason: 'The queue must resume for newly visible rows');
        expect(tester.takeException(), isNull);
      }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
    }
  }
}
