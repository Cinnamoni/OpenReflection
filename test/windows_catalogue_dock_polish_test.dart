// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final language in ['en','ar']){
    testWidgets('Windows docked catalogue fills its panel and uses the desktop search field ($language)',(tester)async{
      f.size(tester,const Size(1440,960));
      f.mock(code:language,animationMode:'Off',proEdit:true);
      addTearDown(()=>app.selectAppLanguage('en'));
      Finder by(String key)=>find.byKey(ValueKey(key));
      final dock=by('windows-docked-catalogue'),browser=by('windows-browse-Profile'),
        selector=by('windows-editor-choice-Profile');
      final search=find.descendant(of:by('option-search'),matching:find.byType(TextField));
      int renders()=>f.calls.where((c)=>c.method=='render').length;
      Map recipe()=>Map.of(f.calls.lastWhere((c)=>c.method=='render').arguments as Map);
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
        await tester.tap(target);await tester.pumpAndSettle();
      }
      void checkSearch(){
        expect(search.hitTestable(),findsOneWidget);
        final field=tester.widget<TextField>(search);
        expect(field.decoration!.filled,isFalse);
        expect(field.decoration!.border,isNull,reason:'Inherit the Windows outlined field');
        final theme=Theme.of(tester.element(search)).inputDecorationTheme;
        expect(theme.border,isA<OutlineInputBorder>());
        expect(theme.focusedBorder!.borderSide.width,2);
      }
      try{
        app.main();await tester.pumpAndSettle();
        await tap(by('home-choose-photo'));
        await tester.pump(const Duration(seconds:1));await tester.pumpAndSettle();
        final initial=recipe(),count=renders();
        await tap(browser);
        expect(dock,findsOneWidget);
        expect(tester.widget<FractionallySizedBox>(dock).heightFactor,1);
        final column=find.descendant(of:dock,matching:find.byType(Column)).first;
        expect(tester.getSize(column).height,tester.getSize(dock).height);
        expect(Directionality.of(tester.element(dock)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
        checkSearch();
        tester.platformDispatcher.textScaleFactorTestValue=1.25;
        tester.view.physicalSize=const Size(1320,850);
        await tester.pumpAndSettle();
        expect(tester.getSize(column).height,tester.getSize(dock).height);
        await tester.enterText(search,'missing catalogue match');await tester.pumpAndSettle();
        expect(find.text(app.tr('No matching options')),findsOneWidget);
        await tap(find.byTooltip(app.tr('Clear search')));
        expect(tester.widget<TextField>(search).controller!.text,isEmpty);
        expect(renders(),count);expect(recipe(),initial);
        await tap(find.text(app.tr('Show adjustments')));
        expect(dock,findsNothing);
        await tap(selector);
        checkSearch();
        tester.view.physicalSize=const Size(480,340);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        await tester.ensureVisible(search);await tester.pumpAndSettle();
        expect(search.hitTestable(),findsOneWidget);
        expect(tester.takeException(),isNull);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
        expect(renders(),count);expect(recipe(),initial);
        expect(tester.takeException(),isNull);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());app.selectAppLanguage('en');
      }
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
