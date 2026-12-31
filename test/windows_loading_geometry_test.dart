// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixture=HomeRefinementFixture();
  testWidgets('Windows Home reserves portrait bounds while projects load',(tester)async{
    fixture.size(tester,const Size(1280,800));
    final rows=Completer<List<dynamic>?>();
    fixture.mock(projectsResponse:rows,animationMode:'Off');
    app.main();
    await tester.pumpAndSettle();
    final placeholder=find.byKey(const ValueKey('windows-loading-tile-0'));
    final before=tester.getRect(placeholder);
    expect(before.height,closeTo(before.width*4/3,.1));
    expect(find.descendant(of:placeholder,matching:find.byType(CircularProgressIndicator)),findsNothing);
    rows.complete([['a',1700000000000,fixture.png],['b',1699999999999,fixture.png]]);
    await tester.pumpAndSettle();
    final after=tester.getRect(find.byKey(const ValueKey('home-open-project-a')));
    expect((after.topLeft-before.topLeft).distance,lessThan(1));
    expect((after.bottomRight-before.bottomRight).distance,lessThan(1));
    expect(tester.takeException(),isNull);
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}
