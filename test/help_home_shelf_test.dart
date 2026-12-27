// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Home Help shows the actual artwork shelf paging controls ($code)',(tester)async{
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
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Find your way around Home'));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-home')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-home')));
      expect(pager.childrenDelegate.estimatedChildCount,4);
      for(final (index,kind) in [(2,'recent'),(3,'saved')]){
        pager.controller!.jumpToPage(index);await tester.pumpAndSettle();
        final range=find.byKey(ValueKey('home-$kind-range'));
        expect(tester.widget<Text>(range).data,'1–2 / 6');
        final next=find.byKey(ValueKey('home-$kind-next'));
        final previous=find.byKey(ValueKey('home-$kind-previous'));
        expect(tester.widget<IconButton>(previous).onPressed,isNull);
        expect(tester.widget<IconButton>(next).onPressed,isNotNull);
        expect(tester.widget<IconButton>(next).tooltip,app.tr(kind=='recent'?'Next projects':'Next photos'));
        expect(next.hitTestable(),findsNothing);
        expect(find.ancestor(of:next,matching:find.byType(IgnorePointer)).evaluate().any(
          (e)=>(e.widget as IgnorePointer).ignoring),isTrue);
        if(kind=='recent'){
          final resume=find.text(app.tr('Continue editing'));
          expect(resume,findsOneWidget);
          final options=find.byTooltip(app.tr('Project options'));
          expect(options,findsNWidgets(2));
          expect(tester.getRect(resume).bottom,lessThan(tester.getRect(options.first).top));
        }else{
          expect(find.byTooltip(app.tr('Project options')),findsNothing);
        }
        expect(tester.takeException(),isNull);
      }
      expect(fixture.calls.length,calls);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
