// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  testWidgets('Windows Home keeps thumbnail decoding enabled during fast scrolling',(tester)async{
    final fixture=HomeRefinementFixture();
    fixture.size(tester,const Size(1200,720));
    fixture.mock(count:48);
    app.main();
    await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('home-project-gallery'));
    final scroll=find.descendant(of:grid,matching:find.byType(Scrollable)).first;
    final state=tester.state<ScrollableState>(scroll);
    expect(state.position.maxScrollExtent,greaterThan(0));
    for(final velocity in [10000.0,-10000.0]){
      expect(state.position.physics.recommendDeferredLoading(
        velocity,state.position,state.context),isFalse);
      await tester.fling(grid,Offset(0,-velocity.sign*400),velocity.abs());
      await tester.pumpAndSettle();
      expect(find.descendant(of:grid,matching:find.byType(Image)),findsWidgets);
      expect(tester.takeException(),isNull);
    }
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}
