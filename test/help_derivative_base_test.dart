// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final f=HelpFixture();
  const article='Settings › Colour tables › Derivative base starts at Skipper Balanced if no choice was saved. Automatic uses My Calibration when available, otherwise Skipper Legacy. Only creative colour tables inherit this base.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed)
    testWidgets('Help shows the new derivative base preference ($code)',(tester)async{
      final desktop=i.isOdd;
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      addTearDown(()=>app.selectAppLanguage('en'));
      f.viewport(tester,desktop?const Size(760,540):const Size(320,780),scale:desktop?1.5:2);
      app.selectAppLanguage(code);app.appearance.value=i.isEven?'Light':'Dark';
      f.mockSettings(appearance:app.appearance.value);
      expect(app.currentLanguage.strings,contains(article));
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:app.currentLanguage.rtl?TextDirection.rtl:TextDirection.ltr,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final reads=f.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Creative colour table reference'));
      await tester.pumpAndSettle();
      await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-table_styles')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-table_styles')));
      expect(pager.childrenDelegate.estimatedChildCount,5);
      pager.controller!.jumpToPage(4);await tester.pumpAndSettle();
      final example=find.byKey(const ValueKey('help-example-table_styles-3'));
      final rows=find.descendant(of:example,matching:find.byWidgetPredicate((w)=>w is RadioListTile<String>));
      final tiles=tester.widgetList<RadioListTile<String>>(rows).toList();
      expect(tiles.map((w)=>w.value),['Automatic','Skipper','Ideal','Skipper Refined']);
      expect(tiles.map((w)=>w.groupValue).toSet(),{'Skipper Refined'});
      expect(tiles.map((w)=>(w.title as Text).data),
        ['Automatic','Skipper Legacy','Skipper Quality','Skipper Balanced'].map(app.tr));
      expect((tiles.first.subtitle as Text).data,app.trFormat('Based on {table}',{'table':app.tr('Skipper Legacy')}));
      expect(rows.hitTestable(),findsNothing);
      expect(find.descendant(of:example,matching:find.text(app.tr('Creative colour tables inherit the selected base LUT.'))),findsOneWidget);
      await tester.ensureVisible(example);await tester.pumpAndSettle();
      final dir=Platform.environment['HELP_PREVIEW_DIR'];
      if((code=='en'||code=='nb')&&dir!=null){
        await tester.runAsync(()async{
          final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
          final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
          try{await File('$dir/derivative-$code.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
          finally{image.dispose();}
        });
      }
      await f.readDetails(tester,app.tr(article),title:app.tr('Derivative base'));
      expect(f.calls.length,reads);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
    });
}
