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
  const title='Paint or draw a local mask';
  const body='Selective offers Brush, Linear and Radial tools. Brush paints a soft region; with Linear or Radial, drag from full effect toward zero. Switching tools clears the current mask. Choose brightness, contrast or saturation; radius and feather control brush size and transition softness where available.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Local Help illustrates hue ranges and three mask methods ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);app.appearance.value=i.isEven?'Light':'Dark';
      fixture.mockSettings(appearance:app.appearance.value);
      final language=app.currentLanguage;
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      expect(language.strings.containsKey(body),isTrue);
      for(final label in ['Brush','Linear','Radial'])expect(app.tr(body),contains(app.tr(label)));
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-local')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-local')));
      expect(pager.childrenDelegate.estimatedChildCount,3);
      final images=<List<int>>[];
      for(final (index,kind) in ['local-mixer','local-masks'].indexed){
        pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
        final art=find.byKey(ValueKey('help-art-$kind'));
        expect(art,findsOneWidget);
        if(index==0){
          final rail=find.descendant(of:art,matching:find.byWidgetPredicate((w)=>w is ListView&&w.scrollDirection==Axis.horizontal));
          expect(rail,findsOneWidget);
          expect(tester.widget<ListView>(rail).itemExtent,56);
          final red=find.descendant(of:rail,matching:find.byTooltip(app.tr('Red')));
          expect(red,findsOneWidget);
          expect(find.descendant(of:red,matching:find.byIcon(Icons.check)),findsOneWidget);
          expect(red.hitTestable(),findsNothing);
          final sliders=find.descendant(of:art,matching:find.byType(Slider));
          expect(sliders,findsNWidgets(3));
          for(final (axis,limit,value) in [(0,60.0,6.0),(1,100.0,12.0),(2,100.0,0.0)]){
            final control=tester.widget<Slider>(sliders.at(axis));
            expect(control.min,-limit);expect(control.max,limit);expect(control.value,value);
          }
          expect(find.descendant(of:art,matching:find.byTooltip(app.tr('Reset colour'))),findsOneWidget);
          expect(tester.widget<Switch>(find.descendant(of:art,matching:find.byType(Switch))).value,false);
          expect(find.descendant(of:art,matching:find.text(app.tr('Tap the photo to select a colour'))),findsOneWidget);
        }
        if(index==1){
          final slider=find.descendant(of:art,matching:find.byType(Slider));
          expect(slider,findsOneWidget);
          final value=tester.widget<Slider>(slider);
          expect(value.min,-60);expect(value.max,60);expect(value.value,12);
          expect(find.descendant(of:art,matching:find.text('${app.tr('brightness')} ▾')),findsOneWidget);
          expect(find.descendant(of:art,matching:find.byType(ChoiceChip)),findsNWidgets(3));
          expect(find.descendant(of:art,matching:find.text(app.tr('Retry preview'))),findsNothing);
          expect(slider.hitTestable(),findsNothing);
          await fixture.readDetails(tester,app.tr(body));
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
      }
      expect(fixture.calls.length,calls);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
