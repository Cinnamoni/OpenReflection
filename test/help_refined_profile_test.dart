// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  const note='Experimental spectral profile. Fine-grain six-ink mixtures at its default settings.';
  const table='Experimental spectral colour table for hue and brightness. Choose the Skipper Balanced profile for its dedicated finish.';
  const body='Choose the Skipper Balanced profile in Profile or Looks and keep its default settings for the fine-grain six-ink finish. Selecting Skipper Balanced only as Color table or Derivative base is not the same recipe. Compare on your own frame.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Refined profile and standalone table are distinguished in actual Help and picker descriptions ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);app.appearance.value=i.isEven?'Light':'Dark';
      fixture.mockSettings(appearance:app.appearance.value);
      final language=app.currentLanguage;
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      for(final key in [note,table,body,'Skipper Balanced'])expect(language.strings.containsKey(key),isTrue);
      expect(app.optionDescription('Profile','Skipper Refined'),app.tr(note));
      expect(app.optionDescription('Color','Skipper Refined'),app.tr(table));
      for(final label in ['Skipper Balanced','Profile','Looks','Color table','Derivative base']){
        expect(app.tr(body),contains(app.tr(label)),reason:'$code: match actual menu label');
      }
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Skipper Balanced'));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-profiles')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-profiles')));
      expect(pager.childrenDelegate.estimatedChildCount,5);
      pager.controller!.jumpToPage(4);await tester.pumpAndSettle();
      final art=find.byKey(const ValueKey('help-art-refined-profile'));
      expect(art,findsOneWidget);
      expect(find.descendant(of:art,matching:find.text(app.tr(note))),findsOneWidget);
      expect(find.descendant(of:art,matching:find.text(app.tr('Selected'))),findsOneWidget);
      final heart=find.descendant(of:art,matching:find.byKey(const ValueKey('catalogue-favourite-motion')));
      expect(heart,findsOneWidget);
      expect(tester.widget<Transform>(heart).transform.storage[0],1);
      expect(find.ancestor(of:heart,matching:find.byType(IgnorePointer)).evaluate().any(
        (e)=>(e.widget as IgnorePointer).ignoring),isTrue);
      await fixture.readDetails(tester,app.tr(body),title:app.tr('Skipper Balanced'));
      expect(fixture.calls.length,calls);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
