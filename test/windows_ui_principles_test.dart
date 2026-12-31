// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final brightness in Brightness.values) {
    testWidgets(
        'Windows $brightness commands share geometry across Quick and Pro',
        (tester) async {
      app.appearance.value = brightness == Brightness.light ? 'Light' : 'Dark';
      addTearDown(() => app.appearance.value = 'Dark');
      for (final pro in [false, true]) {
        final theme = app.studioTheme(brightness, proEditor: pro);
        expect(theme.appBarTheme.centerTitle, isFalse);
        expect(
            theme.appBarTheme.titleTextStyle, theme.dialogTheme.titleTextStyle);
        expect(theme.textTheme.titleLarge, theme.dialogTheme.titleTextStyle);
        final ring = theme.textButtonTheme.style!.side!;
        expect(ring.resolve({WidgetState.focused})!.width, 2);
        expect(ring.resolve({WidgetState.hovered}), isNull);
        expect(ring.resolve({WidgetState.disabled, WidgetState.focused}), isNull);
        final focus = theme.inputDecorationTheme.focusedBorder!;
        expect(focus.borderSide.width, 2);
        expect(focus.borderSide.color, theme.colorScheme.primary);
        expect(theme.menuTheme.style!.backgroundColor!.resolve({}),
            theme.colorScheme.surface);
        expect(theme.popupMenuTheme.color, theme.colorScheme.surface);
        await tester.pumpWidget(MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Wrap(children: [
                FilledButton(onPressed: () {}, child: const Text('Apply')),
                OutlinedButton(onPressed: () {}, child: const Text('Edit')),
                TextButton(onPressed: () {}, child: const Text('Cancel')),
                IconButton(
                    onPressed: () {},
                    tooltip: 'Close',
                    icon: const Icon(Icons.close)),
              ]),
            )));
        await tester.pumpAndSettle();
        for (final type in [
          FilledButton,
          OutlinedButton,
          TextButton,
          IconButton
        ]) {
          expect(tester.getSize(find.byType(type)).height, 38, reason: '$type');
        }
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  }

  testWidgets('Android keeps padded touch controls', (tester) async {
    final theme = app.studioTheme(Brightness.dark);
    expect(theme.materialTapTargetSize, MaterialTapTargetSize.padded);
    expect(theme.filledButtonTheme.style!.minimumSize!.resolve({})!.height, 52);
    expect(theme.filledButtonTheme.style!.shape!.resolve({}),
        isA<StadiumBorder>());
    expect(theme.appBarTheme.centerTitle, isTrue);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
