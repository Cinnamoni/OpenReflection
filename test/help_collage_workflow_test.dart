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
  const shuffle='Choose Pinned, Hanging or Scatter, then use Shuffle in the top toolbar. It rearranges the prints while keeping each photo’s own crop settings.';
  const body='Use Layout to choose a template. In Photo, select a picture on the preview, drag to reposition it and pinch to zoom. Spacing controls margins, gaps and corners; Paper changes the background. Swipe sideways through the controls if they do not all fit.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Collage Help illustrates selection, arrangement and editing ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);fixture.mockSettings(appearance:i.isEven?'Light':'Dark');
      final language=app.currentLanguage;
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      expect(language.strings.containsKey(body),isTrue);
      for(final label in ['Layout','Photo','Spacing','Paper'])expect(app.tr(body),contains(app.tr(label)));
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      expect(app.appearance.value,i.isEven?'Light':'Dark');
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-collage')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-collage')));
      expect(pager.childrenDelegate.estimatedChildCount,5);
      final images=<List<int>>[];
      for(final (index,kind) in ['collage-select','collage-layout','collage-editor','collage-shuffle'].indexed){
        pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
        final art=find.byKey(ValueKey('help-art-$kind'));
        expect(art,findsOneWidget);
        if(index==1){
          final layout=find.text('Grid');
          expect(layout,findsOneWidget);
          expect(find.ancestor(of:layout,matching:find.byType(Semantics)).evaluate().any(
            (e)=>(e.widget as Semantics).properties.selected==true),isTrue);
          final card=find.ancestor(of:layout,matching:find.byType(AnimatedContainer)).first;
          expect(tester.widget<AnimatedContainer>(card).duration,Duration.zero);
          expect(tester.widget<InkWell>(find.descendant(of:card,matching:find.byType(InkWell))).onTap,isNull);
        }
        if(index==2){
          // Photo is a real per-photo crop tool, not another template strip.
          expect(find.text('Columns'),findsNothing);
          expect(find.text('Grid'),findsNothing);
          expect(find.text('2 / 4'),findsOneWidget);
          for(final label in ['Previous position','Next position','Replace photo','Remove photo']){
            expect(find.byTooltip(app.tr(label)),findsOneWidget);
          }
          final slider=find.byType(Slider);
          expect(slider,findsOneWidget);expect(tester.widget<Slider>(slider).min,1);
          expect(tester.widget<Slider>(slider).max,5);
          expect(tester.widget<Slider>(slider).value,1.6);
          expect(find.byIcon(Icons.zoom_in),findsOneWidget);
          expect(find.text(app.tr('Reset')).evaluate().isNotEmpty||
            find.byTooltip(app.tr('Reset')).evaluate().isNotEmpty,isTrue);
          final photo=find.text(app.tr('Photo'));
          expect(find.ancestor(of:photo,matching:find.byType(Semantics)).evaluate().any(
            (e)=>(e.widget as Semantics).properties.selected==true),isTrue);
          // The user can read the guide but cannot crop or remove a photo.
          expect(find.ancestor(of:slider,matching:find.byType(IgnorePointer)).evaluate().any(
            (e)=>(e.widget as IgnorePointer).ignoring),isTrue);
        }
        if(index==1)await fixture.readDetails(tester,app.tr(body));
        if(index==3){
          final within=find.descendant(of:art,matching:find.byTooltip(app.tr('Shuffle')));
          expect(within,findsOneWidget);expect(within.hitTestable(),findsNothing);
          expect(find.descendant(of:art,matching:find.byKey(const ValueKey('help-collage-shuffle-board'))),findsOneWidget);
          final scatter=find.descendant(of:art,matching:find.text('Scatter'));
          expect(scatter,findsOneWidget);
          expect(find.ancestor(of:scatter,matching:find.byType(Semantics)).evaluate().any(
            (e)=>(e.widget as Semantics).properties.selected==true),isTrue);
          expect(app.currentLanguage.strings.containsKey(shuffle),isTrue);
          await fixture.readDetails(tester,app.tr(shuffle),title:app.tr('Shuffle a layout'));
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
        for(final earlier in images.take(3))expect(images[3],isNot(equals(earlier)));
      }
      expect(fixture.calls.length,calls);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
