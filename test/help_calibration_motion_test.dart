// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Calibration Help depicts actual guided controls ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);app.appearance.value=i.isEven?'Light':'Dark';
      fixture.mockSettings(appearance:app.appearance.value);
      final direction=app.currentLanguage.rtl?TextDirection.rtl:TextDirection.ltr;
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Measure a calibration chart'));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-wizard')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-wizard')));
      expect(pager.childrenDelegate.estimatedChildCount,4);
      for(final (index,stage,actions) in [
        (1,'Transfer sheet 1',['Chart is already displayed','Review calibration chart']),
        (2,'Capture sheet 1',['Choose chart photo','Transfer chart again','Photograph chart'])
      ]){
        pager.controller!.jumpToPage(index);await tester.pumpAndSettle();
        final progress=find.byWidgetPredicate((w)=>w is LinearProgressIndicator&&
          w.semanticsLabel==app.tr('Calibration progress'));
        expect(progress,findsOneWidget);
        expect(tester.widget<LinearProgressIndicator>(progress).value,(index+1)/4);
        final heading=find.text('${index+1} / 4 · ${app.tr(stage)}');
        expect(heading,findsOneWidget);
        expect(tester.getRect(progress).bottom,lessThan(tester.getRect(heading).top));
        for(final label in actions){
          final item=find.text(app.tr(label));
          expect(item,findsWidgets);
          final control=find.ancestor(of:item,matching:find.byWidgetPredicate((w)=>w is ButtonStyleButton));
          expect(control,findsOneWidget);
          expect(tester.getRect(control).top,greaterThan(tester.getRect(heading).bottom));
          expect(find.ancestor(of:control,matching:find.byType(IgnorePointer)).evaluate().any(
            (e)=>(e.widget as IgnorePointer).ignoring),isTrue);
          expect(control.hitTestable(),findsNothing);
        }
        expect(find.byIcon(Icons.restart_alt),findsOneWidget);
        expect(tester.takeException(),isNull);
      }
      pager.controller!.jumpToPage(3);await tester.pumpAndSettle();
      final example=find.byKey(const ValueKey('help-example-wizard-2'));
      expect(example,findsOneWidget);
      expect(find.descendant(of:example,matching:find.byKey(const ValueKey('help-art-chart-measured'))),findsOneWidget);
      for(final text in [app.tr('All 60 patches measured'),'${app.tr('Marker IDs')} · 100/100',
        '${app.tr('Lighting')} · 92/100','${app.tr('Sampling')} · 89/100',
        '${app.tr('Mixtures')} · 94/100',app.tr('View patch confidence'),app.tr('Apply calibration')]){
        expect(find.descendant(of:example,matching:find.text(text)),findsOneWidget);
      }
      final quality=find.descendant(of:example,matching:find.byType(LinearProgressIndicator));
      expect(quality,findsNWidgets(4));
      expect(quality.evaluate().map((e)=>(e.widget as LinearProgressIndicator).value),[1,.92,.89,.94]);
      final confidence=find.descendant(of:example,matching:find.text(app.tr('View patch confidence')));
      expect(confidence.hitTestable(),findsNothing,reason:'A Help measurement is a sample only');
      expect(tester.takeException(),isNull);
      expect(fixture.calls.length,calls);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
