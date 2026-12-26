// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  final calls=fixture.calls;
  final viewport=fixture.viewport;
  final openSettings=fixture.openSettings;
  final visibleTap=fixture.visibleTap;
  const docs=HelpFixture.docs;
  testWidgets('Help menu contains all 27 illustrated guides; every chapter is readable and navigable',(tester)async{
    viewport(tester,const Size(393,851));await openSettings(tester);
    await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    expect(find.widgetWithText(AppBar,'Help'),findsOneWidget);
    expect(find.text('Getting started'),findsOneWidget);
    final settingsReads=calls.length;
    for(final group in docs){
      await visibleTap(tester,find.text(group.first.$2));
      for(int i=0;i<group.length;i++){
        final (id,title)=group[i];
        final heading=find.byKey(ValueKey('help-title-$id'));
        final scroll=find.byKey(const ValueKey('help-document-scroll'));
        expect(heading,findsOneWidget);expect(tester.widget<Text>(heading).data,title);
        expect(find.text('Illustrations are examples, not actual panel output.'),findsOneWidget);
        // At least one illustrated panel and ordinary text are in the actual article.
        expect(find.byKey(const ValueKey('help-visual')),findsOneWidget);
        final scenes=find.byKey(ValueKey('help-scenes-$id'));
        expect(scenes,findsOneWidget);
        final pager=tester.widget<PageView>(scenes);
        final count=pager.childrenDelegate.estimatedChildCount!;
        expect(count,greaterThanOrEqualTo(3));
        for(int panel=1;panel<count;panel++){
          pager.controller!.jumpToPage(panel);
          await tester.pumpAndSettle();
          expect(tester.takeException(),isNull,reason:'$id example $panel');
        }
        pager.controller!.jumpToPage(0);
        await tester.pumpAndSettle();
        final step=find.text('Step by step');
        if(step.evaluate().isEmpty)await tester.scrollUntilVisible(step,150,scrollable:find.descendant(of:scroll,matching:find.byType(Scrollable)).first);
        await tester.ensureVisible(step);await tester.pumpAndSettle();
        expect(tester.takeException(),isNull,reason:id);
        await tester.tap(find.byKey(const ValueKey('help-read-steps')));
        await tester.pumpAndSettle();
        expect(tester.state<ScrollableState>(find.descendant(of:scroll,matching:find.byType(Scrollable)).first).position.pixels,greaterThan(0));
        if(i+1<group.length){
          await visibleTap(tester,find.byKey(const ValueKey('help-next-guide')),
            scrollable:find.descendant(of:scroll,matching:find.byType(Scrollable)).first);
          final position=tester.state<ScrollableState>(find.descendant(of:scroll,matching:find.byType(Scrollable)).first).position;
          expect(position.pixels,closeTo(0,0.01));
        }else{
          await visibleTap(tester,find.byKey(const ValueKey('help-contents')),
            scrollable:find.descendant(of:scroll,matching:find.byType(Scrollable)).first);
        }
      }
    }
    expect(calls.length,settingsReads,reason:'Reading articles is offline and read-only');
    expect(tester.takeException(),isNull);
  });
}
