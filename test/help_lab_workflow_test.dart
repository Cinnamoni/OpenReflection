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
  const title='Inspect difficult regions';
  const body='With Advanced adjustments enabled and an eligible Regional Diffusion colour image, open Tools › Shadow inspection. Blue marks shadow fallback, yellow marks areas just above the cutoff and green marks normal processing. Mark black/white endpoints adds red for those endpoints. The overlay is temporary and is not sent to the frame.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Lab Help illustrates four-way comparison, test sheet and shadow overlay ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);app.appearance.value=i.isEven?'Light':'Dark';
      fixture.mockSettings(appearance:app.appearance.value);
      final language=app.currentLanguage;
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      expect(language.strings.containsKey(body),isTrue);
      for(final label in ['Advanced adjustments','Tools','Shadow inspection','Mark black/white endpoints'])expect(app.tr(body),contains(app.tr(label)));
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-lab')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-lab')));
      expect(pager.childrenDelegate.estimatedChildCount,5);
      final images=<List<int>>[];
      for(final (index,kind) in ['lab-four','lab-sheet','lab-shadow'].indexed){
        pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
        final art=find.byKey(ValueKey('help-art-$kind'));
        expect(art,findsOneWidget);
        if(index==0){
          for(final letter in ['A','B','C','D']){
            expect(find.descendant(of:art,matching:find.text(letter)),findsOneWidget,
              reason:'The compact example must label all four actual Lab panels');
          }
        }
        if(index==1){
          final crop=find.descendant(of:art,matching:find.byKey(const ValueKey('sheet-crop-chrome')));
          expect(crop,findsOneWidget);
          expect(tester.widget<AnimatedContainer>(crop).duration,Duration.zero);
          expect(tester.getSize(crop).width,closeTo(126*592/1200,.001));
          final build=find.descendant(of:art,matching:find.widgetWithText(FilledButton,app.tr('Build sheet')));
          expect(build,findsOneWidget);
          expect(build.hitTestable(),findsNothing);
          expect(find.descendant(of:art,matching:find.text(app.tr('Drag to compare the same crop across six rendering settings.'))),findsOneWidget);
        }
        if(index==2){
          for(final (label,colour) in [
            ('Shadow fallback',const Color(0xff3286ff)),
            ('Just above cutoff',const Color(0xffffce36)),
            ('Black/white endpoints',Colors.transparent)
          ]){
            final marker=find.descendant(of:art,matching:find.byKey(ValueKey('shadow-legend-$label')));
            expect(marker,findsOneWidget);
            expect(tester.widget<AnimatedContainer>(marker).duration,Duration.zero);
            final decoration=tester.widget<AnimatedContainer>(marker).decoration as BoxDecoration;
            expect(decoration.color,colour);
            expect(find.descendant(of:art,matching:find.text(app.tr(label))),findsOneWidget);
          }
          final checkbox=find.descendant(of:art,matching:find.byType(CheckboxListTile));
          expect(tester.widget<CheckboxListTile>(checkbox).value,false);
          expect(checkbox.hitTestable(),findsNothing);
          await fixture.readDetails(tester,app.tr(body),title:app.tr(title));
        }
        expect(tester.takeException(),isNull);
        if(code=='en'||code=='nb'){
          await tester.ensureVisible(art);await tester.pumpAndSettle();
          final boundary=tester.renderObject<RenderRepaintBoundary>(art);
          final bytes=await tester.runAsync(()async{
            final image=await boundary.toImage(pixelRatio:1);
            final png=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
            if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir){
              await File('$dir/$code-$kind.png').writeAsBytes(png);
            }
            image.dispose();return png;
          });
          images.add(bytes!);
        }
      }
      if(images.isNotEmpty){
        expect(images[0],isNot(equals(images[1])));
        expect(images[1],isNot(equals(images[2])));
        expect(images[0],isNot(equals(images[2])));
      }
      expect(fixture.calls.length,calls);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
