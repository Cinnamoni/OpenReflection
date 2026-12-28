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
  const title='Set up a comfortable page';
  const detail='Use the reading preview and page navigation. If available for the document type, adjust text size, margins and monochrome or manga mode before reviewing.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Reading Help uses the actual inactive page navigation ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);app.appearance.value=i.isEven?'Light':'Dark';
      fixture.mockSettings(appearance:app.appearance.value);
      final direction=app.currentLanguage.rtl?TextDirection.rtl:TextDirection.ltr;
      expect(app.currentLanguage.strings.containsKey(detail),isTrue);
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(i.isEven?Brightness.light:Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr(title));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-reading')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-reading')));
      expect(pager.childrenDelegate.estimatedChildCount,4);
      final captures=<List<int>>[];
      for(final index in [1,2]){
        pager.controller!.jumpToPage(index+1);await tester.pumpAndSettle();
        final position=find.widgetWithText(TextButton,'3 of 40');
        expect(position,findsOneWidget);
        expect(find.byIcon(Icons.chevron_left),findsWidgets);
        expect(find.byIcon(Icons.chevron_right),findsWidgets);
        expect(find.widgetWithText(FilledButton,app.tr('Review page')),findsOneWidget);
        expect(find.ancestor(of:position,matching:find.byType(IgnorePointer)).evaluate().any(
          (e)=>(e.widget as IgnorePointer).ignoring),isTrue);
        expect(position.hitTestable(),findsNothing);
        final menu=find.byKey(const ValueKey('help-reader-menu'));
        if(index==1){
          expect(menu,findsOneWidget);
          final entries=find.descendant(of:menu,matching:find.byWidgetPredicate((w)=>w is PopupMenuItem<String>));
          expect(entries.evaluate().map((e)=>(e.widget as PopupMenuItem<String>).value),
            ['mono','manga','size+','size-','margin+','margin-']);
          for(final label in ['Monochrome','Manga','Larger text','Smaller text','Wider margins','Narrower margins']){
            expect(find.descendant(of:menu,matching:find.text(app.tr(label))),findsOneWidget);
          }
          final checked=find.descendant(of:menu,matching:find.byWidgetPredicate((w)=>w is CheckedPopupMenuItem<String>));
          expect(checked.evaluate().map((e)=>(e.widget as CheckedPopupMenuItem<String>).checked),[true,false]);
          expect(entries.hitTestable(),findsNothing);
        }else{expect(menu,findsNothing);}
        if(code=='en'||code=='nb'){
          final example=find.byKey(ValueKey('help-example-reading-$index'));
          await tester.ensureVisible(example);await tester.pumpAndSettle();
          final art=find.ancestor(of:example,matching:find.byType(RepaintBoundary)).first;
          final boundary=tester.renderObject<RenderRepaintBoundary>(art);
          final bytes=await tester.runAsync(()async{
            final image=await boundary.toImage();
            final bytes=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
            if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir)
              File('$dir/reading-$code-$index.png').writeAsBytesSync(bytes);
            image.dispose();return bytes;
          });
          captures.add(bytes!);
        }
        expect(tester.takeException(),isNull);
      }
      if(captures.isNotEmpty)expect(captures[0],isNot(equals(captures[1])),reason:'Setup and sending are distinct illustrations');
      await fixture.readDetails(tester,app.tr(detail));
      expect(fixture.calls.length,calls);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
