// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
      app.selectAppLanguage(code);app.appearance.value=i.isEven?"Light":"Dark";
      fixture.mockSettings(appearance:app.appearance.value);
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
      final widths=<double>[];
      for(final (index,value) in ['-12','0','12'].indexed){
        pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
        final example=find.byKey(ValueKey('help-example-adjust-$index'));
        final button=find.descendant(of:example,matching:find.widgetWithText(TextButton,value));
        expect(button,findsOneWidget);
        widths.add(tester.getSize(button).width);
        final control=find.descendant(of:example,matching:find.byKey(const ValueKey('help-direct-brightness')));
        expect(control,findsOneWidget);
        Finder inside(Finder matching)=>find.descendant(of:control,matching:matching);
        final brightness=app.tr('Brightness');
        expect(inside(find.text(brightness)),findsOneWidget);
        expect(inside(find.byIcon(Icons.expand_more)),findsOneWidget);
        expect(inside(find.byTooltip('$brightness −1')),findsOneWidget);
        expect(inside(find.byTooltip('$brightness +1')),findsOneWidget);
        expect(inside(find.byTooltip('$brightness · ${app.tr('Enter value')}')),findsOneWidget);
        expect(inside(find.byIcon(Icons.restart_alt_outlined)),findsNothing);
        expect(inside(find.byIcon(Icons.info_outline)),findsNothing);
        final slider=tester.widget<Slider>(inside(find.byType(Slider)));
        expect(slider.min,-60);expect(slider.max,60);expect(slider.value,double.parse(value));
        final ticks=inside(find.byWidgetPredicate((w)=>w is CustomPaint&&w.painter?.runtimeType.toString()=='_Graduations'));
        expect(ticks,findsOneWidget);
        expect(tester.takeException(),isNull);
      }
      expect(widths[1],closeTo(widths[0],.1));
      expect(widths[2],closeTo(widths[0],.1));
      pager.controller!.jumpToPage(4);await tester.pumpAndSettle();
      final art=find.byKey(const ValueKey('help-art-precision-number'));
      expect(art,findsOneWidget);
      expect(find.text(app.tr('Enter value')),findsOneWidget);
      await fixture.readDetails(tester,app.tr(body),title:app.tr(title));
      expect(tester.takeException(),isNull);
      final preview=find.byKey(const ValueKey('help-example-adjust-3'));
      expect(preview,findsOneWidget);
      final field=find.descendant(of:preview,matching:find.byType(TextFormField));
      final apply=find.descendant(of:preview,matching:find.widgetWithText(FilledButton,app.tr('Apply')));
      expect(field,findsOneWidget);
      expect(apply,findsOneWidget);
      final editor=tester.widget<TextFormField>(field);
      expect(editor.initialValue,'12');
      final input=find.descendant(of:field,matching:find.byType(TextField));
      expect(tester.widget<TextField>(input).keyboardType,const TextInputType.numberWithOptions(signed:true));
      expect(tester.widget<TextField>(input).decoration?.labelText,'-60 – 60');
      expect(tester.widget<TextField>(input).readOnly,isTrue);
      if(code=='en'||code=='nb'){
        await tester.ensureVisible(art);await tester.pumpAndSettle();
        final boundary=tester.renderObject<RenderRepaintBoundary>(art);
        final rgba=await tester.runAsync(()async{
          final image=await boundary.toImage(pixelRatio:1);
          final data=await image.toByteData(format:ui.ImageByteFormat.rawRgba);
          image.dispose();
          return data;
        });
        final colors=<int>{};
        for(int p=0;p<rgba!.lengthInBytes;p+=4)colors.add(rgba.getUint32(p));
        expect(colors.length,greaterThan(12),reason:'The native numeric dialog is painted, not a generic keypad');
      }
      expect(fixture.calls.length,calls,reason:'Help remains offline and read-only');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
