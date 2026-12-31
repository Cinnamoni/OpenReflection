// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

import 'support/image_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async { await app.loadLanguagePacks(); });
  test('Hand preference only overrides explicit physical placement', () {
    expect(app.androidActionDirection(null), isNull);
    expect(app.androidActionDirection({'androidLeft': false}), isNull);
    expect(app.androidActionDirection({'androidLeft': true}), TextDirection.rtl);
    expect(app.androidActionDirection({'androidRight': true}), TextDirection.ltr);
  });
  testWidgets('Library only offers to clear after loading', (tester) async {
    var presses=0;
    for(final busy in [true,false]){
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:app.AndroidLibraryStatus(
        busy:busy,label:'No results',clear:()=>presses++))));
      expect(find.text('No results'),busy?findsNothing:findsOneWidget);
      expect(find.byType(TextButton),busy?findsNothing:findsOneWidget);
    }
    await tester.tap(find.byType(TextButton));
    expect(presses,1);
  });
  for (final brightness in Brightness.values) {
    testWidgets('Android $brightness interface', (tester) async {
      app.appearance.value = brightness == Brightness.dark ? 'Dark' : 'Light';
      addTearDown(() => app.appearance.value = 'Dark');
      final theme = app.studioTheme(brightness);
      expect(theme.cardTheme.elevation, 0);
      expect(theme.dropdownMenuTheme.inputDecorationTheme!.focusedBorder!.borderSide.width, 2);
      for (final ink in [theme.switchTheme.trackColor!, theme.checkboxTheme.fillColor!]) {
        expect(ink.resolve({WidgetState.selected}), theme.colorScheme.primary);
        expect(ink.resolve({WidgetState.selected, WidgetState.disabled}), isNull);
      }
      for (final animate in [true, false]) {
        final feedback=app.androidCommandFeedback(theme, animate:animate, quiet:true);
        for(final style in [feedback.filledButtonTheme.style!, feedback.iconButtonTheme.style!,
            feedback.outlinedButtonTheme.style!, feedback.textButtonTheme.style!]){
          expect(style.enableFeedback, isFalse);
          expect(style.animationDuration, Duration(milliseconds:animate?80:0));
          if(!animate) expect(style.splashFactory, NoSplash.splashFactory);
        }
        expect(feedback.filledButtonTheme.style!.minimumSize!.resolve({})!.height,52);
      }
      final readable=brightness==Brightness.light?Colors.black:Colors.white;
      expect(app.androidReadableAccent(readable,brightness),readable);
      expect(app.androidReadableAccent(readable.withAlpha(128),brightness),isNull);
      expect(app.androidReadableAccent(const Color(0xff808080),brightness),isNull);
      expect(app.androidReadableAccent(null,brightness),isNull);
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

  for (final mode in ['Light', 'Dark', 'OLED', 'High contrast']) {
    testWidgets('Android Review geometry and accessibility in $mode', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      app.contrastMode.value = mode == 'High contrast';
      app.appearance.value = app.highContrast ? 'Dark' : mode;
      addTearDown(() {
        app.contrastMode.value = false;
        app.appearance.value = 'Dark';
      });
      final theme = app.studioTheme(mode == 'Light' ? Brightness.light : Brightness.dark);
      final colors = theme.colorScheme;
      final flat=mode=='OLED'||app.highContrast;
      expect(theme.dialogTheme.elevation,flat?0:6);
      expect(theme.popupMenuTheme.elevation,flat?0:3);
      if(flat){
        final edge=(theme.dialogTheme.shape! as RoundedRectangleBorder).side;
        expect(edge.style,BorderStyle.solid);
        expect(edge.color.alpha,greaterThan(0));
      }
      if(app.highContrast)expect(theme.dividerTheme.color,colors.onSurface);
      double contrast(Color a, Color b) {
        final x = a.computeLuminance() + .05;
        final y = b.computeLuminance() + .05;
        return x > y ? x / y : y / x;
      }
      expect(contrast(colors.primary, colors.onPrimary), greaterThanOrEqualTo(4.5));
      expect(contrast(colors.surface, colors.onSurface), greaterThanOrEqualTo(4.5));
      if (mode == 'OLED') expect(colors.surface, Colors.black);
      final png = onePixelPng();
      for (final size in const [Size(320,640), Size(360,780), Size(480,600), Size(800,420), Size(1024,768)]) {
        tester.view.physicalSize = size;
        for (final direction in TextDirection.values) {
          for (final factor in [1.0, 2.0]) {
            await tester.pumpWidget(MaterialApp(
              theme: theme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  disableAnimations: true, textScaler: TextScaler.linear(factor)),
                child: Directionality(textDirection: direction, child: child!)),
              home: app.Review(png, 'Review photo', hardware: 'other'),
            ));
            await tester.pumpAndSettle();
            final action = find.byKey(const ValueKey('transfer-primary'));
            final artwork = find.byKey(const ValueKey('transfer-artwork'));
            final bounds = tester.getRect(action);
            final proof = tester.getRect(artwork);
            final mat = tester.widget<Container>(find.byKey(const ValueKey('review-artwork-mat'))).color!;
            expect(mat.red, mat.green);
            expect(mat.blue, mat.green);
            if (mode == 'OLED') expect(mat, Colors.black);
            expect(bounds.height, greaterThanOrEqualTo(48));
            expect(bounds.width, greaterThanOrEqualTo(48));
            expect(bounds.intersect(Offset.zero & size), bounds);
            expect(proof.shortestSide, greaterThan(0));
            expect(proof.overlaps(bounds), isFalse);
            expect(action.hitTestable(), findsOneWidget);
            expect(tester.getSemantics(action).label, contains(app.tr('Share image')));
            await tester.pump(const Duration(milliseconds: 250));
            expect(tester.getRect(action), bounds);
            expect(tester.getRect(artwork), proof);
            expect(tester.takeException(), isNull);
          }
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }, semanticsEnabled: true, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }
}
