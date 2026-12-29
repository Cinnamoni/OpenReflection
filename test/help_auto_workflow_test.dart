// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
      'When the preview is ready, Auto suggestions opens with a recommended result. Auto can keep the current edit when scores are close (Current edit recommended). Tap a thumbnail and Apply, or Compare any two. Clear lead, Similar results and Limited verification describe estimates, not physical measurements.',
      ['Auto suggestions','Apply','Compare any two','Current edit recommended','Clear lead','Similar results','Limited verification']),
    ('auto-learning','Learn from my choices',
      'In Tools › Auto preferences, optionally enable Learn from my choices. Auto selections adjust future scores by up to 3 points on this device only. Turn it off to stop learning, or use Reset learned preferences to clear what Auto learned. Tap Save preferences and wait for saving to finish.',
      ['Tools','Auto preferences','Learn from my choices','Reset learned preferences','Save preferences']),
    ('auto-inspect','Inspect changes',
      'In Auto suggestions, swipe across the preview or tap a thumbnail. Choose Previous edit, Original or Recommended, then use Hold to compare. Inspect changes finds up to three different regions. Pinch to inspect and use Reset zoom to return to fit.',
      ['Auto suggestions','Previous edit','Original','Recommended','Hold to compare','Inspect changes','Reset zoom']),
    ('auto-refine','Refine',
      'Use Refine to choose a goal and evaluate variants. Open More options for Combine (mix compatible Profile, Color and Dither choices; tap Preview) or Save as Profile. Locks are respected. Tap Apply to use a result, or Previous suggestions to revisit an earlier set.',
      ['Refine','More options','Combine','Profile','Color','Dither','Preview','Apply','Save as Profile','Previous suggestions']),
    ('auto-feedback','Rate frame result',
      'Enable Learn from my choices in Auto preferences and wait for the physical frame to refresh. Open Library › Sent, tap the direct delivery and choose Rate frame result. Local ratings adjust future preferences for that frame model; Reset learned preferences clears them. The rating is not a physical colour measurement. You can also tap Rate frame result on the success screen.',
      ['Learn from my choices','Auto preferences','Library','Sent','Rate frame result','Reset learned preferences']),
    ('auto-retry','Retry preview',
      'Tap Retry preview on the missing thumbnail to try again without recalculating scores. If the reference preview fails, use Hold to compare again.',
      ['Retry preview','Hold to compare']),
  ];
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Auto has accurate localized illustrated stages ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);
      app.appearance.value=i.isEven?"Light":"Dark";
      fixture.mockSettings(appearance:app.appearance.value);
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
      expect(pager.childrenDelegate.estimatedChildCount,8);
      final illustrations=<int>{};
      for(final (j,(kind,title,body,labels)) in panels.indexed){
        expect(language.strings.containsKey(body),isTrue);
        for(final label in labels)expect(app.tr(body),contains(app.tr(label)),reason:'$code: actual label $label');
        pager.controller!.jumpToPage(j+1);await tester.pumpAndSettle();
        final art=find.byKey(ValueKey('help-art-$kind'));
        expect(art,findsOneWidget);
        final example=find.byKey(ValueKey('help-example-auto-$j'));
        expect(example,findsOneWidget);
        final uiLabels=[['Comparing profiles'],['Auto suggestions','Compare any two','Apply'],
          ['Review before applying','Learn from my choices','Save preferences'],['Hold to compare','Previous edit'],
          ['Combine','Save as Profile','Apply'],['Rate frame result'],['Auto suggestions','Compare any two','Apply']][j];
        for(final label in uiLabels)expect(find.descendant(of:example,matching:find.text(app.tr(label))),findsWidgets);
        if([1,3,4].contains(j)){
          final first=find.descendant(of:example,matching:find.byKey(const ValueKey('help-auto-card-0')));
          final second=find.descendant(of:example,matching:find.byKey(const ValueKey('help-auto-card-1')));
          expect(first,findsOneWidget);expect(second,findsOneWidget);
          final a=tester.widget<Material>(first),b=tester.widget<Material>(second);
          expect(a.shape,isA<RoundedRectangleBorder>());
          expect(b.shape,isA<RoundedRectangleBorder>());
          expect((a.shape as RoundedRectangleBorder).side.width,j==3?1:2);
          expect((b.shape as RoundedRectangleBorder).side.width,j==3?2:1);
          expect(a.color,isNot(b.color));
          final selected=j==3?b:a;
          expect(selected.color,i.isEven?const Color(0xffe5d5ff):const Color(0xff403253));
          expect(tester.getSize(first).height,closeTo(tester.getSize(second).height,.1));
          final scores=find.descendant(of:example,matching:find.byWidgetPredicate((w)=>
            w is Text&&RegExp(r'^\d+\.\d/100$').hasMatch(w.data??'')));
          expect(scores,findsNWidgets(2));
          expect(tester.getCenter(scores.at(0)).dy,closeTo(tester.getCenter(scores.at(1)).dy,.1));
          expect(find.descendant(of:example,matching:find.byTooltip(app.tr('Zoom preview'))),findsNWidgets(2));
          if(j==4){
            final menu=find.descendant(of:example,matching:find.byKey(const ValueKey('help-auto-more-menu')));
            expect(menu,findsOneWidget);
            expect(find.descendant(of:menu,matching:find.byType(PopupMenuItem<String>)),findsNWidgets(2));
            expect(find.descendant(of:example,matching:find.byTooltip(app.tr('More options'))),findsOneWidget);
            expect(find.descendant(of:example,matching:find.text(app.tr('Starting point'))),findsOneWidget);
            expect(find.descendant(of:example,matching:find.text(app.tr('Too dark')+' 1')),findsOneWidget);
            expect(find.descendant(of:example,matching:find.byTooltip(app.tr('Previous suggestions'))),findsOneWidget);
          }else{
            expect(find.descendant(of:first,matching:find.text(app.tr('Recommended'))),findsOneWidget);
            expect(find.descendant(of:second,matching:find.text(app.tr('Natural'))),findsOneWidget);
            expect(find.descendant(of:first,matching:find.text(app.tr('Applied'))),findsOneWidget);
          }
          expect(find.descendant(of:example,matching:find.byIcon(Icons.check_circle)),findsNothing,
            reason:'Auto uses one highlighted tile, not Library selection badges');
        }
        if(j==6){
          final first=find.descendant(of:example,matching:find.byKey(const ValueKey('help-auto-card-0')));
          final second=find.descendant(of:example,matching:find.byKey(const ValueKey('help-auto-card-1')));
          expect(first,findsOneWidget);expect(second,findsOneWidget);
          final retry=find.descendant(of:second,matching:find.byTooltip(app.tr('Retry preview')));
          expect(retry,findsOneWidget);
          expect(find.descendant(of:retry,matching:find.byIcon(Icons.broken_image_outlined)),findsOneWidget);
          expect(retry.hitTestable(),findsNothing,reason:'Help never triggers a native preview');
          expect(find.descendant(of:first,matching:find.byTooltip(app.tr('Zoom preview'))),findsOneWidget);
          expect(find.descendant(of:second,matching:find.byTooltip(app.tr('Zoom preview'))),findsNothing);
          expect(find.descendant(of:first,matching:find.text('94.2/100')),findsOneWidget);
          expect(find.descendant(of:second,matching:find.text('91.6/100')),findsOneWidget);
          expect(tester.getSize(first).height,closeTo(tester.getSize(second).height,.1));
        }
        if(j==5){
          final caption=find.byWidgetPredicate((w)=>w is Text&&w.data!=null&&
            w.data!.contains(app.tr('Library'))&&w.data!.contains(app.tr('Sent'))&&
            w.data!.contains(app.tr('Rate frame result')));
          expect(caption,findsOneWidget,reason:'The compact slide must explain the pictured Library route');
          expect(find.text(app.tr(body)),findsNothing);
        }
        if(j==2){
          expect(find.descendant(of:example,matching:find.byType(SwitchListTile)),findsNWidgets(2));
          const review='Tools › Auto preferences lets you choose an optimisation preference and Fast, Balanced or Thorough search depth. Thorough checks more options; Fast takes less time. Turn on Review before applying to keep the current edit until Apply; choose Keep current edit to dismiss suggestions.';
          expect(language.strings.containsKey(review),isTrue);
          for(final label in ['Review before applying','Apply','Keep current edit'])expect(app.tr(review),contains(app.tr(label)));
        }
        expect(find.text(app.tr(title)),findsWidgets);
        if(code=='en')expect(find.text(app.tr(body)),findsNothing,reason:'The default tour displays a short caption, not the full paragraph');
        await fixture.readDetails(tester,app.tr(body),title:app.tr(title));
        expect(tester.takeException(),isNull);
        if(code=='en'||code=='nb'){
          await tester.ensureVisible(art);await tester.pumpAndSettle();
          final boundary=tester.renderObject<RenderRepaintBoundary>(art);
          final signature=await tester.runAsync(()async{
            final image=await boundary.toImage(pixelRatio:1);
            final data=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
            final colors=<int>{};
            int hash=17;
            for(int p=0;p<data.lengthInBytes;p+=4){
              final pixel=data.getUint32(p);
              colors.add(pixel);hash=(hash*31+pixel)&0x7fffffff;
            }
            expect(colors.length,greaterThan(12),reason:'$kind must paint a real scene');
            if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir){
              final png=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
              await File('$dir/$code-$kind.png').writeAsBytes(png);
            }
            image.dispose();
            return hash;
          });
          illustrations.add(signature!);
        }
      }
      if(code=='en'||code=='nb')expect(illustrations.length,7);
      expect(fixture.calls.length,calls,reason:'Help remains offline and read-only');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
