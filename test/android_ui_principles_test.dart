// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Android $brightness interface', (tester) async {
      app.appearance.value = brightness == Brightness.dark ? 'Dark' : 'Light';
      addTearDown(() => app.appearance.value = 'Dark');
      final theme = app.studioTheme(brightness);
      expect(theme.iconTheme.size, 24);
      expect(theme.appBarTheme.iconTheme!.size, 24);
      expect(theme.textTheme.bodyMedium!.fontSize, 16);
      expect(theme.textTheme.bodyMedium!.color, theme.colorScheme.onSurface);
      expect(theme.textTheme.bodySmall!.fontSize, 14);
      expect(theme.listTileTheme.horizontalTitleGap, 8);
      expect(app.studioTheme(brightness, proEditor: true).colorScheme.primary,
          isNot(theme.colorScheme.primary));
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }
}
