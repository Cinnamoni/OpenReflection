// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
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
      app.selectAppLanguage(code);fixture.mockSettings();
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
        if(index==1)await fixture.readDetails(tester,app.tr(body));
        expect(tester.takeException(),isNull);
        if(code=='en'||code=='nb'){
          final painter=tester.widget<CustomPaint>(art).painter!;
          final bytes=await tester.runAsync(()async{
            final recorder=ui.PictureRecorder();
            painter.paint(Canvas(recorder),const Size(132,166));
            final picture=recorder.endRecording();
            final image=await picture.toImage(132,166);
            final png=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
            if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir){
              await File('$dir/$code-$kind.png').writeAsBytes(png);
            }
            image.dispose();picture.dispose();return png;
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
