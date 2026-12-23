// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  final viewport=fixture.viewport;
  final openSettings=fixture.openSettings;
  final visibleTap=fixture.visibleTap;
  testWidgets('Help searches full document contents in both languages and restores the category list',(tester)async{
    viewport(tester,const Size(360,780));await openSettings(tester);
    await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final search=find.byKey(const ValueKey('help-search'));
    await tester.enterText(search,'patch detection');await tester.pumpAndSettle();
    final wizard=find.byKey(const ValueKey('help-guide-wizard'));
    expect(wizard,findsOneWidget);expect(find.byKey(const ValueKey('help-guide-first')),findsNothing);
    await visibleTap(tester,wizard);
    expect(find.byKey(const ValueKey('help-title-wizard')),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text,'patch detection');
    await tester.enterText(search,'feltgjenkjenning');await tester.pumpAndSettle();
    expect(wizard,findsOneWidget);
    await tester.enterText(search,'loading the selected image again');await tester.pumpAndSettle();
    final troubleshoot=find.byKey(const ValueKey('help-guide-troubleshoot'));
    expect(troubleshoot,findsOneWidget);expect(wizard,findsNothing);
    await tester.enterText(search,'laste inn valgt bilde på nytt');await tester.pumpAndSettle();
    expect(troubleshoot,findsOneWidget);
    await tester.enterText(search,'fine-grained GitHub token');await tester.pumpAndSettle();
    final updates=find.byKey(const ValueKey('help-guide-updates'));
    expect(updates,findsOneWidget);expect(troubleshoot,findsNothing);
    await tester.enterText(search,'finmasket GitHub-token');await tester.pumpAndSettle();
    expect(updates,findsOneWidget);
    await tester.enterText(search,'blends the pigment dots');await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-guide-saved')),findsOneWidget);
    // Search uses Unicode text, so non-Latin queries must not become empty or match everything.
    app.selectAppLanguage('zh');
    await tester.enterText(search,app.tr('Updates and protecting your work'));await tester.pumpAndSettle();
    expect(updates,findsOneWidget);expect(find.byKey(const ValueKey('help-guide-first')),findsNothing);
    app.selectAppLanguage('ar');
    await tester.enterText(search,app.tr('Dithering and smooth gradients'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-guide-dither')),findsOneWidget);
    app.selectAppLanguage('en');
    await tester.enterText(search,'xyznonexistent');await tester.pumpAndSettle();
    expect(find.text('No matching help guides'),findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-guide-first')),findsOneWidget);
    expect(find.text('Getting started'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
