// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final f=HelpFixture();
  for(final (desktop,language) in [(true,'en'),(true,'ar'),(false,'en')])
    testWidgets('Help article step numbers align and Windows numbers scale ($desktop,$language)',(tester)async{
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
      f.viewport(tester,desktop?const Size(1200,800):const Size(390,844));
      f.mockSettings();
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=f.calls.length;
      final search=find.byKey(const ValueKey('help-search'));
      await tester.enterText(search,app.tr('Find your way around Home'));await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-home')));
      await f.visibleTap(tester,find.byKey(const ValueKey('help-read-steps')));
      final article=find.byKey(const ValueKey('help-document-scroll'));
      final badge=find.byKey(const ValueKey('help-step-badge-1'));
      final badgeTwo=find.byKey(const ValueKey('help-step-badge-2'));
      final title=find.byKey(const ValueKey('help-step-title-1'));
      final number=find.descendant(of:badge,matching:find.byType(Text));
      expect(article,findsOneWidget);expect(badge,findsOneWidget);expect(badgeTwo,findsOneWidget);
      final normalSize=tester.getSize(badge),normalTitle=tester.getRect(title);
      void alignment(){
        final a=tester.getRect(badge),b=tester.getRect(badgeTwo),heading=tester.getRect(title);
        expect(a.size,b.size);
        expect(a.left,b.left);
        if(language=='ar')expect(a.left-heading.right,closeTo(desktop?8:12,.01));
        else expect(heading.left-a.right,closeTo(desktop?8:12,.01));
        final digits=tester.getRect(number);
        expect(a.contains(digits.topLeft),isTrue);
        expect(digits.right,lessThanOrEqualTo(a.right));
        expect(digits.bottom,lessThanOrEqualTo(a.bottom));
      }
      alignment();
      if(desktop){
        expect(tester.widget<Text>(number).textScaler,isNull);
        tester.platformDispatcher.textScaleFactorTestValue=2;await tester.pumpAndSettle();
        expect(tester.getSize(badge).width,greaterThan(normalSize.width));
        expect(tester.getRect(title).width,greaterThan(normalTitle.width));
        alignment();
        tester.view.physicalSize=const Size(640,400);await tester.pumpAndSettle();
        await tester.ensureVisible(badge);await tester.pumpAndSettle();
        expect(tester.getRect(title).left,greaterThanOrEqualTo(0));
        expect(tester.getRect(title).right,lessThanOrEqualTo(640));
        alignment();
      }else{
        expect(normalSize,const Size.square(30));
        expect(tester.widget<Text>(number).textScaler,TextScaler.noScaling);
        tester.platformDispatcher.textScaleFactorTestValue=2;await tester.pumpAndSettle();
        expect(tester.getSize(badge),normalSize);alignment();
      }
      expect(tester.takeException(),isNull);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(article,findsNothing);
      expect(find.byKey(const ValueKey('help-title-home')),findsOneWidget);
      expect(f.calls.length,calls,reason:'Article layout and navigation remain read-only');
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
      app.selectAppLanguage('en');
    });
}
