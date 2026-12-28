// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  const body="Choose the Skipper Quality profile, then open Image finish (Dither in Pro Edit) and its options. Ideal softening appears with the Skipper Quality colour table, Hybrid Diffusion and PC-98 off. Start at 20% and check fine outlines; 0% leaves the original render unchanged. Softening blends source colours before dithering, not after.";
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Ideal softening has a distinct localized walkthrough ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);fixture.mockSettings();
      final language=app.currentLanguage;
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      expect(language.strings.containsKey(body),isTrue);
      final detail=app.tr(body);
      for(final label in ['Skipper Quality','Ideal softening','Hybrid Diffusion','PC-98']){
        expect(detail,contains(app.tr(label)),reason:'$code: match actual menu labels');
      }
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Ideal softening'));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-dither')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-dither')));
      expect(pager.childrenDelegate.estimatedChildCount,5);
      pager.controller!.jumpToPage(4);await tester.pumpAndSettle();
      final art=find.byKey(const ValueKey('help-art-ideal-softening'));
      expect(art,findsOneWidget);
      await fixture.readDetails(tester,detail);
      expect(tester.takeException(),isNull);
      if(code=='en'||code=='nb'){
        // Inspect the actual painter's pixels: the hard division in the
        // upper example changes colour abruptly; the lower source edge is
        // gently blended, rather than another generic icon or dot diagram.
        final painter=tester.widget<CustomPaint>(art).painter!;
        final rgba=await tester.runAsync(()async{
          final recorder=ui.PictureRecorder();
          painter.paint(Canvas(recorder),const Size(132,166));
          final picture=recorder.endRecording();
          final image=await picture.toImage(132,166);
          final data=await image.toByteData(format:ui.ImageByteFormat.rawRgba);
          image.dispose();picture.dispose();
          return data!;
        });
        int red(int x,int y)=>rgba!.getUint8((y*132+x)*4);
        expect(red(63,40),70);expect(red(69,40),255);
        expect(red(63,125),inInclusiveRange(100,180));
        expect(red(69,125),inInclusiveRange(155,235));
        expect(red(69,125),greaterThan(red(63,125)));
      }
      expect(fixture.calls.length,calls,reason:'Help remains offline and read-only');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  const workflows=[
    ('first','Share from another app','incoming-share',2,
      "In another Android app, share a photo and choose OpenReflection. If Choose your frame appears, pick a frame and tap Continue. The shared photo opens in the current editor without a second picker. Retry reuses the shared photo when offered. Share 2–12 photos at once to open the collage editor."),
    ('saved','Export several photos','batch-export',4,
      "Tap Done or the checkmark, then open the three-dot menu on Send photo. Choose Batch export, select up to 12 photos, then save the ZIP of PNGs. Fit or Fill is applied separately to each photo. Manual zoom, pan, rotation, flip and local masks are not copied."),
  ];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
  for(final (guide,title,kind,page,body) in workflows){
    testWidgets('$guide has a distinct localized workflow illustration ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);fixture.mockSettings();
      final language=app.currentLanguage;
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(i.isEven?Brightness.dark:Brightness.light),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      expect(language.strings.containsKey(title),isTrue);
      expect(language.strings.containsKey(body),isTrue);
      final actual=app.tr(body);
      if(guide=='first'){
        for(final label in ['OpenReflection','Choose your frame','Continue','Retry']){
          expect(actual,contains(app.tr(label)));
        }
      }else{
        for(final label in ['Done','Send photo','Batch export','Fit','Fill']){
          expect(actual,contains(app.tr(label)));
        }
      }
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(ValueKey('help-guide-$guide')));
      final pager=tester.widget<PageView>(find.byKey(ValueKey('help-scenes-$guide')));
      expect(pager.childrenDelegate.estimatedChildCount,guide=='saved'?6:5);
      pager.controller!.jumpToPage(page);await tester.pumpAndSettle();
      expect(find.byKey(ValueKey('help-art-$kind')),findsOneWidget);
      await fixture.readDetails(tester,actual);
      expect(tester.takeException(),isNull);
      expect(fixture.calls.length,calls,reason:'Help remains offline and read-only');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
