// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  const title='Choose the divider direction';
  const body='In the full A/B screen, Compare colours or Auto’s Compare any two, tap A ↕ B for top-and-bottom comparison or A | B to return to left and right. Drag the divider or pinch to inspect; Reset zoom returns to fit. Auto and colour comparisons keep your inspected area and divider if a preview needs retrying.';
  const panels=[
    ('compare-original','Original / edit'),
    ('compare-left-right','Pin A then compare B'),
    ('compare-top-bottom','Compare above and below'),
  ];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Comparison Help shows both divider directions and their real controls ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);fixture.mockSettings();
      final language=app.currentLanguage;
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      expect(language.strings.containsKey(title),isTrue);
      expect(language.strings.containsKey(body),isTrue);
      for(final label in ['A/B','Compare colours','Compare any two','A ↕ B','A | B','Reset zoom']){
        expect(app.tr(body),contains(app.tr(label)),reason:'$code: match the actual comparison control');
      }
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-compare')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-compare')));
      expect(pager.childrenDelegate.estimatedChildCount,6);
      final signatures=<int>{};
      for(final (j,(kind,label)) in panels.indexed){
        pager.controller!.jumpToPage(j+1);await tester.pumpAndSettle();
        final art=find.byKey(ValueKey('help-art-$kind'));
        expect(art,findsOneWidget);
        expect(find.text(app.tr(label)),findsWidgets);
        if(j==2){await fixture.readDetails(tester,app.tr(body),title:app.tr(title));}
        expect(tester.takeException(),isNull);
        if(code=='en'||code=='nb'){
          final painter=tester.widget<CustomPaint>(art).painter!;
          final signature=await tester.runAsync(()async{
            final recorder=ui.PictureRecorder();
            painter.paint(Canvas(recorder),const Size(132,166));
            final picture=recorder.endRecording();
            final image=await picture.toImage(132,166);
            final data=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
            int pixel(int x,int y)=>data.getUint32((y*132+x)*4);
            const white=0xffffffff;
            if(j==1){expect(pixel(66,30),white);expect(pixel(30,83),isNot(white));}
            if(j==2){expect(pixel(30,83),white);expect(pixel(66,30),isNot(white));}
            int hash=17;
            for(int p=0;p<data.lengthInBytes;p+=4)hash=(hash*31+data.getUint32(p))&0x7fffffff;
            image.dispose();picture.dispose();
            return hash;
          });
          signatures.add(signature!);
        }
      }
      if(code=='en'||code=='nb')expect(signatures.length,3);
      expect(fixture.calls.length,calls,reason:'Help remains offline and read-only');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
