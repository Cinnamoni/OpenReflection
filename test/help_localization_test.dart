// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  final calls=fixture.calls;
  final mockSettings=fixture.mockSettings;
  final viewport=fixture.viewport;
  final openSettings=fixture.openSettings;
  final visibleTap=fixture.visibleTap;
  const docs=HelpFixture.docs;
  testWidgets('All articles fit narrow Bokmål layout at accessibility text size',(tester)async{
    viewport(tester,const Size(320,780),scale:1.8);
    await openSettings(tester,nb:true,brightness:Brightness.light);
    await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    for(final group in docs){
      await visibleTap(tester,find.byKey(ValueKey('help-guide-${group.first.$1}')));
      for(int i=0;i<group.length;i++){
        final heading=find.byKey(ValueKey('help-title-${group[i].$1}'));
        expect(heading,findsOneWidget);
        final visual=find.byKey(const ValueKey('help-visual'));
        expect(visual,findsOneWidget);
        expect(tester.takeException(),isNull,reason:group[i].$1);
        final pager=tester.widget<PageView>(find.byKey(ValueKey('help-scenes-${group[i].$1}')));
        for(int page=1;page<pager.childrenDelegate.estimatedChildCount!;page++){
          pager.controller!.jumpToPage(page);await tester.pumpAndSettle();
          expect(tester.takeException(),isNull,reason:'${group[i].$1} slide $page');
        }
        final end=find.byKey(ValueKey(i+1<group.length?'help-next-guide':'help-contents'));
        await visibleTap(tester,end);
        expect(tester.takeException(),isNull,reason:group[i].$1);
      }
    }
  });
  testWidgets('Help supports Settings search, Bokmål, narrow displays and large text',(tester)async{
    viewport(tester,const Size(320,780),scale:1.8);
    await openSettings(tester,nb:true,brightness:Brightness.light);
    final search=find.byKey(const ValueKey('settings-search'));
    await tester.enterText(search,'Mål et kalibreringsark');await tester.pumpAndSettle();
    final result=find.widgetWithText(ListTile,'Mål et kalibreringsark');
    expect(result,findsOneWidget);
    await visibleTap(tester,result);
    // Settings search highlights the relevant article row inside Help.
    await visibleTap(tester,find.widgetWithText(ListTile,'Mål et kalibreringsark'));
    final scroll=find.byKey(const PageStorageKey('help-slide-scroll-wizard-0'));
    expect(find.byKey(const ValueKey('help-title-wizard')),findsOneWidget);
    expect(find.text('Mål et kalibreringsark'),findsOneWidget);
    final semantics=tester.ensureSemantics();
    try{
      await expectLater(tester,meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester,meetsGuideline(androidTapTargetGuideline));
    }finally{semantics.dispose();}
    final warning=find.text('Ikke fotografer hjelpeillustrasjonen. Bruk det ekte testarket som kalibreringsskjermen lager.');
    if(warning.evaluate().isEmpty)await tester.scrollUntilVisible(warning,220,scrollable:find.descendant(of:scroll,matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(warning);await tester.pumpAndSettle();
    expect(warning,findsOneWidget);expect(tester.takeException(),isNull);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(scroll,findsNothing);
  });
  testWidgets('Help leaves the original interactive tour available',(tester)async{
    viewport(tester,const Size(360,780));await openSettings(tester);
    await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    await visibleTap(tester,find.text('Getting started'));
    expect(find.byType(app.WelcomeTour),findsOneWidget);
    await tester.tap(find.text('Skip'));await tester.pumpAndSettle();
    expect(find.byType(app.WelcomeTour),findsNothing);
    expect(find.text('Send your first photo'),findsOneWidget);
  });
  testWidgets('Getting started uses the original five short slides and Get started action',(tester)async{
    viewport(tester,const Size(360,780));await openSettings(tester);
    await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    await visibleTap(tester,find.text('Getting started'));
    expect(find.byType(app.WelcomeTour),findsOneWidget);
    final tour=find.descendant(of:find.byType(app.WelcomeTour),matching:find.byType(PageView));
    expect(tester.widget<PageView>(tour).childrenDelegate.estimatedChildCount,5);
    const headings=['Choose photo','Frame your photo','Try a look','Check the preview','Send to frame'];
    for(int i=0;i<headings.length;i++){
      expect(find.text(headings[i]),findsOneWidget);
      expect(find.text('Skip'),findsOneWidget);
      expect(find.byKey(const ValueKey('help-read-steps')),findsNothing);
      await visibleTap(tester,find.text(i==headings.length-1?'Get started':'Next'));
    }
    expect(find.byType(app.WelcomeTour),findsNothing);
    expect(find.text('Send your first photo'),findsOneWidget);
    expect(calls.where((c)=>c.method=='setting'&&c.arguments['key']=='tourSeen').length,1);
    expect(tester.takeException(),isNull);
  });
  for(final code in ['en','nb','zh','hi','es','ar','fr','ja','vi']){
    testWidgets('Animation timing help is searchable and readable ($code)',(tester)async{
      viewport(tester,const Size(320,780),scale:1.8);
      app.selectAppLanguage(code);mockSettings();
      final language=app.currentLanguage;
      expect(language.code,code);
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final search=find.byKey(const ValueKey('help-search'));
      final article=find.byKey(const ValueKey('help-guide-troubleshoot'));
      const title="Progress animation looks uneven";
      const body="The illuminated edge follows an estimated time and can pause near the end while the app waits for completion. The percentage is based on completed work. If motion is choppy during the run, long-press Auto after it finishes or the OpenReflection title on Home to open Preview timing. After a direct send, open the three-dot menu › Transfer diagnostics. If available, share the timing report and describe when the stutter occurs.";
      final reads=calls.length;
      expect(search,findsOneWidget,reason:language.code);
      expect(language.strings.containsKey(title),isTrue,reason:language.code);
      expect(language.strings.containsKey(body),isTrue,reason:language.code);
      final heading=app.tr(title),detail=app.tr(body);
      expect(detail,contains(app.tr('Preview timing')));
      expect(detail,contains(app.tr('Transfer diagnostics')));
      await tester.enterText(search,heading);await tester.pumpAndSettle();
      expect(article,findsOneWidget,reason:language.code);
      await visibleTap(tester,article);
      expect(find.byKey(const ValueKey('help-document-scroll')),findsNothing);
      await visibleTap(tester,find.byKey(const ValueKey('help-read-steps')));
      final step=find.text(heading);
      final scroll=find.descendant(of:find.byKey(const ValueKey('help-document-scroll')),matching:find.byType(Scrollable)).first;
      if(step.evaluate().isEmpty)await tester.scrollUntilVisible(step,200,scrollable:scroll,maxScrolls:100);
      await tester.ensureVisible(step);await tester.pumpAndSettle();
      expect(step,findsOneWidget);
      expect(Directionality.of(tester.element(step)),direction);
      final text=find.text(detail);
      if(text.evaluate().isEmpty)await tester.scrollUntilVisible(text,200,scrollable:scroll,maxScrolls:100);
      await tester.ensureVisible(text);await tester.pumpAndSettle();
      expect(text,findsOneWidget);
      expect(tester.takeException(),isNull,reason:language.code);
      expect(calls.length,reads,reason:'Help stays local and read-only');
    });
  }

  for(final code in ['en','nb','zh','hi','es','ar','fr','ja','vi']){
    for(final guide in [
      ('projects',"Browse large libraries","In Manage, search with words from the title and album in any order. Common Latin accents are optional (cafe matches Café). Hold a shortened album name to see the full name. In Manage or View all for Favourites or Sent, scroll down to reveal Back to top in the toolbar.",'Back to top'),
      ('profiles',"Try difficult scenes","Skipper Legacy automatically adapts to cool night scenes, dark cyan and magenta, soft spotlights, warm lamplight and muted sage-green portraits. Skipper Textured helps with broad flat colours; Neon and Pastel Balanced help with difficult hues. No profile adds physical inks.","Skipper Balanced"),
      ('colours',"Skin, blush and pinks","The built-in Skipper Legacy calibration softens excessive red in skin, helps pink petals stay rose-coloured and adjusts warm cream and crimson shades without a separate texture pass. Profiles using Skipper Legacy share this correction automatically. Imported LUT and My Calibration remain separate. The six-ink panel still cannot reproduce every vivid pink or red.",'Imported LUT'),
    ]){
      testWidgets('Current library and calibration help is searchable and readable (${code}/${guide.$1})',(tester)async{
        viewport(tester,const Size(320,780),scale:1.8);
        app.selectAppLanguage(code);mockSettings();
        final language=app.currentLanguage;
        expect(language.code,code);
        final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
        await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
          builder:(_,child)=>Directionality(textDirection:direction,child:child!),
          home:const app.Workspace(null,null)));
        await tester.pumpAndSettle();
        await visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
        final reads=calls.length;
        expect(language.strings.containsKey(guide.$2),isTrue);
        expect(language.strings.containsKey(guide.$3),isTrue);
        final heading=app.tr(guide.$2),detail=app.tr(guide.$3);
        expect(detail,contains(app.tr(guide.$4)));
        await tester.enterText(find.byKey(const ValueKey('help-search')),heading);await tester.pumpAndSettle();
        final result=find.byKey(ValueKey('help-guide-${guide.$1}'));
        expect(result,findsOneWidget);
        await visibleTap(tester,result);
        expect(find.byKey(const ValueKey('help-document-scroll')),findsNothing);
        await visibleTap(tester,find.byKey(const ValueKey('help-read-steps')));
        final scroll=find.descendant(of:find.byKey(const ValueKey('help-document-scroll')),matching:find.byType(Scrollable)).first;
        final step=find.text(heading);
        if(step.evaluate().isEmpty)await tester.scrollUntilVisible(step,180,scrollable:scroll,maxScrolls:100);
        await tester.ensureVisible(step);await tester.pumpAndSettle();
        expect(Directionality.of(tester.element(step)),direction);
        final text=find.text(detail);
        if(text.evaluate().isEmpty)await tester.scrollUntilVisible(text,180,scrollable:scroll,maxScrolls:100);
        await tester.ensureVisible(text);await tester.pumpAndSettle();
        expect(text,findsOneWidget);
        expect(tester.takeException(),isNull);
        expect(calls.length,reads);
      });
    }
  }

}
