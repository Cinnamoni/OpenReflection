// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixture=HomeRefinementFixture();
  for(final pro in [false,true]){
    testWidgets('Windows Auto stays above the inspector list (Pro=$pro)',(tester)async{
      fixture.size(tester,const Size(1440,960));
      fixture.mock(animationMode:'Off',proEdit:pro);
      app.main();
      await tester.pumpAndSettle();
      Finder by(String key)=>find.byKey(ValueKey('windows-$key'));
      Future<void> tap(Finder target)async{
        await tester.tap(target);
        await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(by('section-Adjust'));
      final run=by('run-auto'),settings=by('pinned-auto-settings');
      final list=find.byKey(const PageStorageKey('windows-adjustment-list'));
      expect(find.descendant(of:by('inspector-pane'),matching:run),findsOneWidget);
      expect(settings.hitTestable(),findsOneWidget);
      final button=tester.getRect(run);
      expect(button.width,greaterThan(tester.getSize(settings).width));
      expect(tester.getRect(by('auto-summary')).top,greaterThanOrEqualTo(button.bottom));
      expect(tester.getRect(by('pinned-auto')).bottom,lessThanOrEqualTo(tester.getRect(list).top));
      await tester.drag(list,const Offset(0,-280));
      await tester.pumpAndSettle();
      expect(tester.getRect(run),button);
      await tap(by('toggle-inspector'));
      expect(run,findsNothing);
      expect(by('auto-preferences').hitTestable(),findsOneWidget);
      await tap(by('toggle-inspector'));
      expect(run.hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
