// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  Future<void> start(WidgetTester tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.size(tester,const Size(1440,960));
    f.mock(count:60,savedCount:30,animationMode:'Off');
    app.main();
    await tester.pumpAndSettle();
  }
  Finder by(String id)=>find.byKey(ValueKey(id));
  Future<void> escape(WidgetTester tester)async{
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
  }
  testWidgets('Windows Home has a stationary rail and lazy multi-row library',(tester)async{
    await start(tester);
    final grid=by('home-project-gallery');
    final rail=by('home-choose-photo');
    final origin=tester.getTopLeft(rail);
    expect(tester.widget<GridView>(grid).scrollDirection,Axis.vertical);
    expect(tester.getTopLeft(by('home-open-project-p7')).dy,
      greaterThan(tester.getTopLeft(by('home-open-project-a')).dy));
    expect(by('home-open-project-p59'),findsNothing);
    await tester.tap(by('home-open-project-a'),buttons:kSecondaryMouseButton);
    await tester.pumpAndSettle();
    expect(find.text('Rename'),findsOneWidget);
    await escape(tester);
    expect(find.text('Rename'),findsNothing);
    await tester.drag(grid,const Offset(0,-520));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(rail),origin);
    await tester.tap(by('windows-home-size'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compact thumbnails'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(rail),origin);
    await tester.tap(by('home-favourites'));
    await tester.pumpAndSettle();
    expect(tester.widget<GridView>(by('home-saved-gallery')).scrollDirection,Axis.vertical);
    await tester.tap(by('home-sent'));
    await tester.pumpAndSettle();
    expect(by('home-saved-gallery'),findsOneWidget);
    tester.view.physicalSize=const Size(680,740);
    await tester.pumpAndSettle();
    expect(by('windows-home-size'),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });

  testWidgets('Escape leaves a Settings category, then the dialog, then stays home',(tester)async{
    await start(tester);
    await tester.tap(by('windows-home-settings'));
    await tester.pumpAndSettle();
    final dialog=by('windows-preferences-dialog');
    expect(dialog,findsOneWidget);
    final category=by('settings-category-appearance');
    await tester.tap(category);
    await tester.pumpAndSettle();
    await escape(tester);
    expect(dialog,findsOneWidget);
    expect(category,findsOneWidget);
    await escape(tester);
    expect(dialog,findsNothing);
    await escape(tester);
    expect(by('home-dashboard'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
