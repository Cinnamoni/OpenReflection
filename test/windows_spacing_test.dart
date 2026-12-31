// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';
import 'support/image_fixture.dart';

void main() {
  final fixture = HomeRefinementFixture();
  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  Finder by(String id) => find.byKey(ValueKey(id));
  testWidgets('Form edges and actions stay aligned across display scales',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final ratio in [1.0, 1.25, 1.5, 2.0]) {
      tester.view.devicePixelRatio = ratio;
      tester.view.physicalSize = const Size(900, 640) * ratio;
      await tester.pumpWidget(MaterialApp(
          theme: app.studioTheme(Brightness.light),
          home: Scaffold(
              body: app.DesktopFormDialog(
                  title: 'Settings',
                  content: const Text('Options'),
                  actions: [
                TextButton(onPressed: () {}, child: const Text('Cancel')),
                FilledButton(onPressed: null, child: const Text('Save')),
              ]))));
      await tester.pumpAndSettle();
      final cancel = tester.getRect(find.byType(TextButton));
      final save = tester.getRect(find.byType(FilledButton));
      expect(save.left - cancel.right, 8);
      expect(cancel.top, save.top);
      expect(cancel.height, save.height);
      expect(tester.getTopLeft(find.text('Settings')).dx,
          tester.getTopLeft(find.text('Options')).dx);
    }
  }, variant: windows);
  testWidgets('Inspector preserves label, value, reset and slider positions',
      (tester) async {
    fixture.size(tester, const Size(1440, 960));
    fixture.mock(animationMode: 'Off');
    app.main();
    await tester.pumpAndSettle();
    for (final key in ['home-choose-photo', 'windows-section-Adjust']) {
      await tester.tap(by(key));
      await tester.pumpAndSettle();
    }
    List<Rect> row(String name) => [
          for (final prefix in [
            'windows-label',
            'windows-inline-value',
            'windows-reset',
            'value'
          ])
            tester.getRect(by('$prefix-$name'))
        ];
    final before = row('Brightness');
    await tester.tap(find.byTooltip('Brightness +1'));
    await tester.pumpAndSettle();
    expect(row('Brightness'), before);
    expect(before[1].height, before[2].height);
    await tester.tap(by('windows-reset-Brightness'));
    await tester.pumpAndSettle();
    expect(row('Brightness'), before);
    for (final menu in [
      find.widgetWithText(SubmenuButton, 'View'),
      by('windows-workspace-presets'),
      find.text('Comfortable controls').last
    ]) {
      await tester.ensureVisible(menu);
      await tester.tap(menu);
      await tester.pumpAndSettle();
    }
    final comfortable = row('Brightness');
    expect(comfortable[1].height, 38);
    expect(comfortable[2].height, 38);
    expect(comfortable[1].height, greaterThan(before[1].height));
    await tester.pumpWidget(const SizedBox.shrink());
  }, variant: windows);
  testWidgets('Home cards and artwork share an eight pixel gutter',
      (tester) async {
    fixture.size(tester, const Size(1440, 960));
    fixture.mock(count: 60, savedCount: 30, animationMode: 'Off');
    app.main();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(by('home-create-heading')).dy,
        tester.getTopLeft(by('home-library-heading')).dy);
    Rect item(String id) => tester.getRect(by('home-open-project-$id'));
    final grid = tester.widget<GridView>(by('home-project-gallery'));
    final columns =
        (grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
            .crossAxisCount;
    expect(item('b').left - item('a').right, closeTo(8, .01));
    expect(item('p$columns').top - item('a').bottom, closeTo(8, .01));
    expect(
        tester.getRect(by('home-create-collage')).top -
            tester.getRect(by('home-choose-photo')).bottom,
        8);
    expect(by('home-open-project-p59'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  }, variant: windows);
  testWidgets('Short RTL forms scroll to the final action at 200 percent',
      (tester) async {
    fixture.size(tester, const Size(460, 280), scale: 2);
    await tester.pumpWidget(MaterialApp(
        theme: app.studioTheme(Brightness.dark),
        home: Directionality(
            textDirection: TextDirection.rtl,
            child: app.DesktopFormDialog(
                title: 'Innstillinger',
                content: const Text(
                    'Velg hvor bildene skal lagres på datamaskinen.'),
                actions: [
                  TextButton(onPressed: () {}, child: const Text('Avbryt')),
                  FilledButton(
                      onPressed: () {}, child: const Text('Lagre endringene'))
                ]))));
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.byType(FilledButton).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: windows);
  testWidgets('Primary Save keeps its minimum in both densities',
      (tester) async {
    fixture.size(tester, const Size(1280, 800));
    for (final density in [
      VisualDensity.standard,
      const VisualDensity(horizontal: -1, vertical: -1)
    ]) {
      await tester.pumpWidget(MaterialApp(
          theme: app
              .studioTheme(Brightness.light)
              .copyWith(visualDensity: density),
          home: app.Review(onePixelPng(), 'Review photo',
              hardware: 'skipper', extra: false)));
      await tester.pumpAndSettle();
      expect(tester.getSize(by('transfer-primary')).height, 44);
    }
  }, variant: windows);
  for (final style in app.DesktopVisualSettings.styles) {
    for (final density in app.DesktopVisualSettings.densities) {
      testWidgets(
          '$style $density command heights survive selection and resizing',
          (tester) async {
        fixture.size(tester, const Size(1440, 900));
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(
                highContrast: style == 'Fluent System',
                disableAnimations: true);
        addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        fixture.messenger.setMockMethodCallHandler(app.bridge, (call) async {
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
                'languageCode': 'nb'
              };
            case 'settings':
              return {
                'presets': '{}',
                'hardware': 'skipper',
                'appearance': 'OLED',
                'animationMode': 'Off'
              };
            case 'list':
            case 'projects':
              return [];
            case 'desktopVisual':
              return jsonEncode(
                  {'style': style, 'density': density, 'systemAccent': true});
          }
          return null;
        });
        app.main();
        await tester.pumpAndSettle();
        final theme = Theme.of(tester.element(by('home-choose-photo')));
        final expected = density == 'Compact' ? 34.0 : 38.0;
        expect(theme.visualDensity.vertical, density == 'Compact' ? -1 : 0);
        // Home uses Windows command geometry rather than Android's 48 px pills.
        final tabs = by('home-library-tabs');
        expect(tester.widget<Material>(tabs).borderRadius,
            BorderRadius.circular(8));
        for (final id in ['home-recent', 'home-favourites', 'home-sent']) {
          final tab = by(id);
          expect(tester.getSize(tab).height, expected);
          final ink = find.descendant(of: tab, matching: find.byType(InkWell));
          expect(tester.widget<InkWell>(ink).borderRadius, BorderRadius.circular(6));
          await tester.tap(tab);
          await tester.pumpAndSettle();
          expect(tester.widget<Semantics>(tab).properties.selected, isTrue);
        }
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        await tester.pumpAndSettle();
        expect(tester.getSize(by('home-sent')).height, greaterThan(expected));
        expect(tester.takeException(), isNull);
        tester.platformDispatcher.textScaleFactorTestValue = 1;
        await tester.pumpAndSettle();
        for (final selected in [false, true]) {
          tester.view.physicalSize =
              selected ? const Size(640, 400) : const Size(1440, 900);
          await tester.pumpWidget(MaterialApp(
              theme: theme,
              home: Scaffold(
                  body: Wrap(children: [
                IconButton(
                    isSelected: selected,
                    onPressed: () {},
                    icon: const Icon(Icons.edit)),
                TextButton(
                    onPressed: selected ? null : () {},
                    child: const Text('Lagre')),
              ]))));
          await tester.pumpAndSettle();
          expect(tester.getSize(find.byType(IconButton)).height, expected);
          expect(tester.getSize(find.byType(TextButton)).height, expected);
        }
        await tester.pumpWidget(const SizedBox.shrink());
      }, variant: windows);
    }
  }
  testWidgets('Library grid uses the same two-axis gutter and outer inset',
      (tester) async {
    fixture.size(tester, const Size(1280, 800));
    fixture.messenger.setMockMethodCallHandler(app.bridge, (call) async {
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
        case 'list':
          return [];
        case 'libraryIndex':
          return jsonEncode({
            'tags': {},
            'trash': [],
            'photos': [
              for (var i = 0; i < 24; i++)
                {
                  'kind': 'sent',
                  'id': 's$i',
                  'date': 1700000000000 + i,
                  'hash': 'sent-$i',
                  'size': 100
                }
            ]
          });
        case 'thumb':
          return fixture.png;
        case 'libraryBrowse':
          return true;
      }
      return null;
    });
    app.main();
    await tester.pumpAndSettle();
    for (final id in ['windows-home-library', 'home-sent']) {
      await tester.tap(by(id));
      await tester.pumpAndSettle();
    }
    final grid = find.byKey(const ValueKey(2));
    final columns = (tester.widget<GridView>(grid).gridDelegate
            as SliverGridDelegateWithFixedCrossAxisCount)
        .crossAxisCount;
    Rect record(int index) => tester.getRect(by('record-sent/s$index'));
    final first = record(23);
    expect(first.left - tester.getRect(grid).left, closeTo(12, .01));
    expect(record(22).left - first.right, closeTo(8, .01));
    expect(record(23 - columns).top - first.bottom, closeTo(8, .01));
    await tester.pumpWidget(const SizedBox.shrink());
  }, variant: windows);
}
