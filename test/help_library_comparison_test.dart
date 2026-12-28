// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final f=HelpFixture();
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
  testWidgets('Library Help depicts actual comparison results ($code)',(tester)async{
    f.viewport(tester,const Size(320,780),scale:2);
    app.selectAppLanguage(code);addTearDown(()=>app.selectAppLanguage('en'));
    f.mockSettings(appearance:i.isEven?'Light':'Dark');
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final calls=f.calls.length;
    await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Projects, albums and favourites'));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-projects')));
    final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-projects')));
    expect(pager.childrenDelegate.estimatedChildCount,8);
    pager.controller!.jumpToPage(6);await tester.pumpAndSettle();
    final example=find.byKey(const ValueKey('help-example-projects-5'));
    expect(example,findsOneWidget);
    expect(find.descendant(of:example,matching:find.widgetWithText(ChoiceChip,'A')),findsOneWidget);
    expect(find.descendant(of:example,matching:find.widgetWithText(ChoiceChip,'B')),findsOneWidget);
    final values=find.descendant(of:example,matching:find.byKey(const ValueKey('library-difference-Brightness')));
    expect(values,findsOneWidget);
    for(final text in [app.tr('Brightness'),'0','15']){
      expect(find.descendant(of:values,matching:find.text(text)),findsOneWidget);
    }
    final send=find.descendant(of:example,matching:find.widgetWithText(FilledButton,'${app.tr('Send')} A'));
    expect(send,findsOneWidget);expect(send.hitTestable(),findsNothing);
    expect(find.descendant(of:example,matching:find.text(app.tr('Save as Profile'))),findsOneWidget);
    expect(tester.takeException(),isNull);
    pager.controller!.jumpToPage(7);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('help-example-projects-6')),findsOneWidget);
    expect(find.text(app.tr('Restore')),findsWidgets);
    expect(f.calls.length,calls);
    expect(tester.takeException(),isNull);
  });
}
