// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixtures=HomeRefinementFixture();
  final mock=fixtures.mock;
  final size=fixtures.size;
  final calls=fixtures.calls;
  testWidgets('Long project search starts at the first matching artwork',(tester)async{
    size(tester,const Size(390,844));mock(count:90);app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    await tester.tap(find.byKey(const ValueKey('manage-projects-scope')));await tester.pumpAndSettle();
    ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
      of:grid,matching:find.byType(Scrollable)).first).position;
    position().jumpTo(position().maxScrollExtent*.70);await tester.pumpAndSettle();
    expect(position().pixels,greaterThan(500));
    await tester.enterText(find.byType(TextField),'Illustration');await tester.pumpAndSettle();
    expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,88);
    expect(position().pixels,0,reason:'Search must expose the first match, not retain the old deep offset.');
    expect(find.byKey(const ValueKey('manage-project-p2')).hitTestable(),findsOneWidget);
  });

  for(final code in ['en','ar']){
    testWidgets('Large Manage grid has quick return and resets sorting/search ($code)',(tester)async{
      final narrow=code=='ar';
      size(tester,narrow?const Size(320,780):const Size(393,851),scale:narrow?1.8:1);
      mock(count:90,code:code);app.main();await tester.pumpAndSettle();
      final manage=find.text(app.tr('Manage'));
      if(manage.evaluate().isEmpty)await tester.scrollUntilVisible(manage,120,scrollable:find.descendant(
        of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
      await tester.ensureVisible(manage);await tester.pumpAndSettle();
      await tester.tap(manage.hitTestable());await tester.pumpAndSettle();
      final grid=find.byKey(const ValueKey('manage-project-grid'));
      final scope=find.byKey(const ValueKey('manage-projects-scope'));
      final top=find.byTooltip(app.tr('Back to top'));
      ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
        of:grid,matching:find.byType(Scrollable)).first).position;
      Future<void> deep()async{
        position().jumpTo(position().maxScrollExtent*.8);await tester.pumpAndSettle();
        expect(position().pixels,greaterThan(position().viewportDimension));
        expect(top.hitTestable(),findsOneWidget);
      }
      expect(top,findsNothing);
      await tester.tap(scope);await tester.pumpAndSettle();
      await deep();await tester.tap(top);await tester.pumpAndSettle();
      expect(position().pixels,0);expect(top,findsNothing);
      expect(find.byKey(const ValueKey('manage-project-a')).hitTestable(),findsOneWidget);
      await deep();
      await tester.enterText(find.byType(TextField),'Illustration');await tester.pumpAndSettle();
      expect(position().pixels,0);expect(find.byKey(const ValueKey('manage-project-p2')).hitTestable(),findsOneWidget);
      await deep();
      final sort=find.byType(DropdownButton<String>);
      await tester.ensureVisible(sort);await tester.tap(sort.hitTestable());await tester.pumpAndSettle();
      await tester.tap(find.text(app.tr('Name')).last);await tester.pumpAndSettle();
      expect(position().pixels,0);expect(top,findsNothing);
      await deep();
      await tester.tap(find.byKey(const ValueKey('manage-clear-filters')).hitTestable());await tester.pumpAndSettle();
      expect(position().pixels,0);expect(top,findsNothing);
      expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,90);
      expect(calls.where((c)=>['removeProject','openProject'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
    });
    testWidgets('Large saved photo grid jumps to the top without opening a photo ($code)',(tester)async{
      final narrow=code=='ar';
      size(tester,narrow?const Size(320,780):const Size(393,851),scale:narrow?1.8:1);
      mock(code:code,savedCount:90);app.main();await tester.pumpAndSettle();
      final tab=find.byKey(ValueKey(narrow?'home-sent':'home-favourites'));
      await tester.ensureVisible(tab);await tester.pumpAndSettle();await tester.tap(tab);await tester.pumpAndSettle();
      final all=find.text(app.tr('View all'));
      await tester.ensureVisible(all);await tester.pumpAndSettle();await tester.tap(all.hitTestable());await tester.pumpAndSettle();
      final grid=find.byKey(const ValueKey('saved-library-grid'));
      final top=find.byTooltip(app.tr('Back to top'));
      final first=find.byKey(ValueKey('saved-library-photo-${narrow?"s":"f"}0.e13'));
      ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
        of:grid,matching:find.byType(Scrollable)).first).position;
      expect(top,findsNothing);
      position().jumpTo(position().maxScrollExtent*.85);await tester.pumpAndSettle();
      expect(top.hitTestable(),findsOneWidget);
      final reads=calls.where((c)=>c.method=='thumb').length;
      await tester.tap(top);await tester.pumpAndSettle();
      expect(position().pixels,0);expect(top,findsNothing);expect(first.hitTestable(),findsOneWidget);
      expect(calls.where((c)=>c.method=='thumb').length-reads,lessThanOrEqualTo(16),
        reason:'Jump directly instead of loading intermediate rows.');
      expect(calls.where((c)=>['saved','remove'].contains(c.method)),isEmpty);
      expect(find.byTooltip(app.tr('Refresh photos')).hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }

}
