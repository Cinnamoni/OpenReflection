// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  const panels=[
    ('frame',3,'smart-framing','Smart framing',
      'In Frame, tap Smart framing to suggest a Fill crop around image detail. Check the edges, then drag or pinch to adjust. Undo restores the previous framing.',
      ['Frame','Smart framing','Fill','Undo']),
    ('compare',4,'immersive-inspect','Inspect full screen',
      'With no pinned A/B reference, tap the artwork once to open an immersive preview. If controls are hidden, tap again to show them; pinch to zoom, use Reset zoom and Close to return. This does not change your crop.',
      ['Reset zoom','Close']),
    ('compare',5,'history-bookmark','Bookmark',
      'Open Tools › History and choose the current or an earlier version. Tap Bookmark to keep that recipe, even after later edits; up to 12 per project. Use Remove bookmark to free a slot, or Restore and Branch into new project to reuse an earlier version.',
      ['Tools','History','Bookmark','Remove bookmark','Restore','Branch into new project']),
    ('lab',4,'lab-accuracy','Colour accuracy',
      'With Pro Edit and Advanced adjustments enabled, open Tools › Report and expand Colour accuracy. Green marks close matches, yellow moderate differences, orange large differences and red very large differences. Pinch to inspect and adjust overlay opacity when a source crop is available. This estimates differences from the source including your edits, not measurements of the physical frame.',
      ['Pro Edit','Advanced adjustments','Tools','Report','Colour accuracy']),
  ];
  const refresh='If saved Auto scores are out of date after feedback or preference changes, open the suggestions and tap Refresh scores. Your recipes, selected edit and earlier suggestion sets remain available.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Help illustrates updated editor tools and score refresh ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);fixture.mockSettings();
      final language=app.currentLanguage;
      final direction=language.rtl?TextDirection.rtl:TextDirection.ltr;
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      final signatures=<int>{};
      Future<void> search(String query)async{
        final field=find.byKey(const ValueKey('help-search'));
        if(field.evaluate().isEmpty)await tester.scrollUntilVisible(field,-220,maxScrolls:30,scrollable:find.byType(Scrollable).first);
        await tester.ensureVisible(field);await tester.pumpAndSettle();
        await tester.enterText(field,app.tr(query));await tester.pumpAndSettle();
      }
      for(final (guide,page,kind,title,body,labels) in panels){
        expect(language.strings.containsKey(body),isTrue);
        expect(language.strings.containsKey(title),isTrue);
        for(final label in labels){
          expect(language.strings.containsKey(label),isTrue,reason:'$code: missing actual label $label');
          expect(app.tr(body),contains(app.tr(label)),reason:'$code: actual label $label');
        }
        await search(title);
        await fixture.visibleTap(tester,find.byKey(ValueKey('help-guide-$guide')));
        final pager=tester.widget<PageView>(find.byKey(ValueKey('help-scenes-$guide')));
        pager.controller!.jumpToPage(page);await tester.pumpAndSettle();
        final art=find.byKey(ValueKey('help-art-$kind'));
        expect(art,findsOneWidget);
        expect(find.text(app.tr(title)),findsWidgets);
        await fixture.readDetails(tester,app.tr(body));
        expect(tester.takeException(),isNull);
        if(code=='en'||code=='nb'){
          final painter=tester.widget<CustomPaint>(art).painter!;
          final signature=await tester.runAsync(()async{
            final recorder=ui.PictureRecorder();
            painter.paint(Canvas(recorder),const Size(132,166));
            final picture=recorder.endRecording();
            final image=await picture.toImage(132,166);
            final data=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!;
            final colors=<int>{};
            int hash=17;
            for(int p=0;p<data.lengthInBytes;p+=4){
              final pixel=data.getUint32(p);colors.add(pixel);hash=(hash*31+pixel)&0x7fffffff;
            }
            expect(colors.length,greaterThan(12));
            if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir){
              final png=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
              await File('$dir/$code-$kind.png').writeAsBytes(png);
            }
            image.dispose();picture.dispose();return hash;
          });
          signatures.add(signature!);
        }
        await tester.pageBack();await tester.pumpAndSettle();
      }
      if(code=='en'||code=='nb')expect(signatures.length,4);
      expect(language.strings.containsKey(refresh),isTrue);
      expect(app.tr(refresh),contains(app.tr('Refresh scores')));
      await search('Refresh scores');
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-auto')));
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-read-steps')));
      final text=find.text(app.tr(refresh));
      if(text.evaluate().isEmpty)await tester.scrollUntilVisible(text,200,scrollable:find.descendant(of:find.byKey(const ValueKey('help-document-scroll')),matching:find.byType(Scrollable)).first);
      expect(text,findsOneWidget);
      expect(fixture.calls.length,calls,reason:'Help remains offline and read-only');
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
