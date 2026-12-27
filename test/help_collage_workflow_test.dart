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
  const title='Choose a layout and style';
  const body='Use Layout to choose a template. In Photo, select a picture on the preview, drag to reposition it and pinch to zoom. Spacing controls margins, gaps and corners; Paper changes the background. Swipe sideways through the controls if they do not all fit.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Collage Help illustrates selection, arrangement and editing ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);fixture.mockSettings();
      final language=app.currentLanguage;
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      expect(language.strings.containsKey(body),isTrue);
      for(final label in ['Layout','Photo','Spacing','Paper'])expect(app.tr(body),contains(app.tr(label)));
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-collage')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-collage')));
      expect(pager.childrenDelegate.estimatedChildCount,4);
      final images=<List<int>>[];
      for(final (index,kind) in ['collage-select','collage-layout','collage-editor'].indexed){
        pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
        final art=find.byKey(ValueKey('help-art-$kind'));
        expect(art,findsOneWidget);
        if(index>0){
          final layout=find.text(index==1?'Grid':'Columns');
          expect(layout,findsOneWidget);
          expect(find.ancestor(of:layout,matching:find.byType(Semantics)).evaluate().any(
            (e)=>(e.widget as Semantics).properties.selected==true),isTrue);
          final card=find.ancestor(of:layout,matching:find.byType(AnimatedContainer)).first;
          expect(tester.widget<AnimatedContainer>(card).duration,Duration.zero);
          expect(tester.widget<InkWell>(find.descendant(of:card,matching:find.byType(InkWell))).onTap,isNull);
        }
        if(index==1)await fixture.readDetails(tester,app.tr(body));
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
