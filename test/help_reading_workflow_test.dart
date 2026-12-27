// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  const title='Set up a comfortable page';
  const detail='Use the reading preview and page navigation. If available for the document type, adjust text size, margins and monochrome or manga mode before reviewing.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Reading Help uses the actual inactive page navigation ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);fixture.mockSettings(appearance:i.isEven?'Light':'Dark');
      final direction=app.currentLanguage.rtl?TextDirection.rtl:TextDirection.ltr;
      expect(app.currentLanguage.strings.containsKey(detail),isTrue);
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-reading')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-reading')));
      expect(pager.childrenDelegate.estimatedChildCount,4);
      for(final index in [1,2]){
        pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
        final position=find.widgetWithText(TextButton,'3 of 40');
        expect(position,findsOneWidget);
        expect(find.byIcon(Icons.chevron_left),findsWidgets);
        expect(find.byIcon(Icons.chevron_right),findsWidgets);
        expect(find.widgetWithText(FilledButton,app.tr('Review page')),findsOneWidget);
        expect(find.ancestor(of:position,matching:find.byType(IgnorePointer)).evaluate().any(
          (e)=>(e.widget as IgnorePointer).ignoring),isTrue);
        expect(position.hitTestable(),findsNothing);
        expect(tester.takeException(),isNull);
      }
      await fixture.readDetails(tester,app.tr(detail));
      expect(fixture.calls.length,calls);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
