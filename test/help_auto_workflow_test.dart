// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  const panels=[
    ('auto-analysis','Let Auto analyse',
      'Open a photo and tap Auto. Editing is locked while Auto analyses and verifies candidates. Tap Cancel Auto during analysis to stop.',
      ['Auto','Cancel Auto']),
    ('auto-ranking','Compare alternatives',
      'When the best preview is ready, Auto suggestions opens automatically in score order. Tap Apply to choose a candidate, or Compare any two to inspect two previews. Scores are estimates, not physical measurements.',
      ['Auto suggestions','Apply','Compare any two']),
    ('auto-learning','Learn from my choices',
      'In Tools › Auto preferences, optionally enable Learn from my choices. Auto selections adjust future scores by up to 3 points on this device only. Turn it off to stop learning, or use Reset learned preferences to clear what Auto learned. Tap Save preferences and wait for saving to finish.',
      ['Tools','Auto preferences','Learn from my choices','Reset learned preferences','Save preferences']),
  ];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Auto has accurate localized illustrated stages ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);fixture.mockSettings();
      final language=app.currentLanguage;
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Learn from my choices'));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-auto')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-auto')));
      expect(pager.childrenDelegate.estimatedChildCount,4);
      final illustrations=<int>{};
      for(final (j,(kind,title,body,labels)) in panels.indexed){
        expect(language.strings.containsKey(body),isTrue);
        for(final label in labels)expect(app.tr(body),contains(app.tr(label)),reason:'$code: actual label $label');
        pager.controller!.jumpToPage(j+1);await tester.pumpAndSettle();
        final art=find.byKey(ValueKey('help-art-$kind'));
        expect(art,findsOneWidget);
        expect(find.text(app.tr(title)),findsWidgets);
        expect(find.text(app.tr(body)),findsWidgets);
        expect(tester.takeException(),isNull);
        if(code=='en'||code=='nb'){
          final painter=tester.widget<CustomPaint>(art).painter!;
          final signature=await tester.runAsync(()async{
            final recorder=ui.PictureRecorder();
            painter.paint(Canvas(recorder),const Size(132,166));
            final picture=recorder.endRecording();
            final image=await picture.toImage(132,166);
            final data=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
            final colors=<int>{};
            int hash=17;
            for(int p=0;p<data.lengthInBytes;p+=4){
              final pixel=data.getUint32(p);
              colors.add(pixel);hash=(hash*31+pixel)&0x7fffffff;
            }
            expect(colors.length,greaterThan(12),reason:'$kind must paint a real scene');
            image.dispose();picture.dispose();
            return hash;
          });
          illustrations.add(signature!);
        }
      }
      if(code=='en'||code=='nb')expect(illustrations.length,3);
      expect(fixture.calls.length,calls,reason:'Help remains offline and read-only');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
