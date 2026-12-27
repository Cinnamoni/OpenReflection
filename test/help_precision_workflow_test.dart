// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  const title='Enter a precise value';
  const body='Tap the slider number (Enter value). Type a whole number within the displayed range, using your keyboard’s usual digits, including Arabic, Hindi or full-width digits. Tap Apply. Fractions and values outside the range are not accepted.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Precision Help explains localized input with a unique keypad ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);fixture.mockSettings();
      final language=app.currentLanguage;
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      expect(language.strings.containsKey(title),isTrue);
      expect(language.strings.containsKey(body),isTrue);
      for(final label in ['Enter value','Apply'])expect(app.tr(body),contains(app.tr(label)));
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-adjust')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-adjust')));
      expect(pager.childrenDelegate.estimatedChildCount,5);
      pager.controller!.jumpToPage(4);await tester.pumpAndSettle();
      final art=find.byKey(const ValueKey('help-art-precision-number'));
      expect(art,findsOneWidget);
      expect(find.text(app.tr('Enter value')),findsOneWidget);
      await fixture.readDetails(tester,app.tr(body),title:app.tr(title));
      expect(tester.takeException(),isNull);
      if(code=='en'||code=='nb'){
        final painter=tester.widget<CustomPaint>(art).painter!;
        final rgba=await tester.runAsync(()async{
          final recorder=ui.PictureRecorder();
          painter.paint(Canvas(recorder),const Size(132,166));
          final picture=recorder.endRecording();
          final image=await picture.toImage(132,166);
          final data=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
          image.dispose();picture.dispose();
          return data;
        });
        // The keypad's last key is highlighted, unlike the other buttons.
        int pixel(int x,int y)=>rgba!.getUint32((y*132+x)*4);
        expect(pixel(106,151),isNot(pixel(26,151)));
        expect(pixel(22,80),isNot(pixel(22,91)));
      }
      expect(fixture.calls.length,calls,reason:'Help remains offline and read-only');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
