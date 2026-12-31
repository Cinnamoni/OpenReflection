// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  Finder by(String id)=>find.byKey(ValueKey(id));
  Future<void> openHistory(WidgetTester tester)async{
    final tab=by('home-sent');
    await tester.ensureVisible(tab);await tester.pumpAndSettle();
    await tester.tap(tab);await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(tab).properties.selected,isTrue);
    expect(f.calls.where((c)=>c.method=='list').last.arguments,isFalse);
  }
  void noWrites(){
    expect(f.calls.where((c)=>const ['render','draft','saveProject','projectTags',
      'removeProject','remove','libraryEdit','saveSettings'].contains(c.method)),isEmpty);
  }
  for(final (code,scale) in [('en',1.0),('ar',2.0)]){
    testWidgets('Windows Home empty export history uses file terminology ($code)',(tester)async{
      f.size(tester,const Size(1120,700),scale:scale);
      f.mock(saved:false,code:code,animationMode:'Off');
      app.main();await tester.pumpAndSettle();
      await openHistory(tester);
      final title=find.text(app.tr('No exported photos yet'));
      final detail=find.text(app.tr('Photos saved to file appear here.'));
      expect(title,findsOneWidget);expect(detail,findsOneWidget);
      if(code=='ar'){
        expect(app.tr('No exported photos yet'),'لا توجد صور مصدّرة بعد');
        expect(app.tr('Photos saved to file appear here.'),'تظهر هنا الصور المحفوظة في ملفات.');
      }
      expect(find.text(app.tr('No sent photos yet')),findsNothing);
      expect(find.text(app.tr('Photos sent to your frame appear here.')),findsNothing);
      await tester.ensureVisible(detail);await tester.pumpAndSettle();
      expect(detail.hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);noWrites();
      await tester.pumpWidget(const SizedBox.shrink());
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));

    testWidgets('Windows Home last export keeps its loading row and opens first export ($code)',(tester)async{
      f.size(tester,const Size(1120,700),scale:scale);
      final pending=Completer<List<String>>();
      f.mock(code:code,animationMode:'Off',savedResponse:pending);
      app.main();await tester.pumpAndSettle();
      await openHistory(tester);
      expect(by('home-saved-loading'),findsOneWidget);
      final label=find.text(app.tr('Last export'));
      expect(label,findsOneWidget);
      final firstBounds=tester.getRect(by('windows-loading-tile-0'));
      final labelRect=tester.getRect(label);
      pending.complete(['export-first.e13','export-second.e13']);
      await tester.pumpAndSettle();
      expect(label,findsOneWidget);
      expect(find.text(app.tr('Last sent')),findsNothing);
      expect(tester.getRect(label),labelRect);
      expect(tester.getRect(by('home-saved-photo-export-first.e13')),firstBounds);
      await tester.tap(label);await f.settleSavedReview(tester);
      expect(f.calls.where((c)=>c.method=='saved').last.arguments,
        {'name':'export-first.e13','stars':false});
      expect(tester.takeException(),isNull);noWrites();
      await tester.pumpWidget(const SizedBox.shrink());
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }

  testWidgets('Android Home empty Sent keeps frame terminology',(tester)async{
    f.size(tester,const Size(393,851));
    f.mock(saved:false,animationMode:'Off');
    app.main();await tester.pumpAndSettle();await openHistory(tester);
    expect(find.text('No sent photos yet'),findsOneWidget);
    expect(find.text('Photos sent to your frame appear here.'),findsOneWidget);
    expect(find.text('No exported photos yet'),findsNothing);
    expect(tester.takeException(),isNull);noWrites();
    await tester.pumpWidget(const SizedBox.shrink());
  },variant:TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('Android Home populated Sent keeps Last sent action',(tester)async{
    f.size(tester,const Size(393,851));
    f.mock(animationMode:'Off');
    app.main();await tester.pumpAndSettle();await openHistory(tester);
    final label=find.text('Last sent');
    expect(label,findsOneWidget);
    expect(find.text('Last export'),findsNothing);
    await tester.ensureVisible(label);await tester.pumpAndSettle();
    await tester.tap(label);await f.settleSavedReview(tester);
    expect(f.calls.where((c)=>c.method=='saved').last.arguments,{'name':'c.e13','stars':false});
    expect(tester.takeException(),isNull);noWrites();
    await tester.pumpWidget(const SizedBox.shrink());
  },variant:TargetPlatformVariant.only(TargetPlatform.android));
}
