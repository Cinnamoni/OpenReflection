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
  const body='In Library › Favourites, tap Gallery view (carousel icon), swipe through the photos and tap the centre photo for actions; tap Grid view to return.';
  for(final (i,code) in ['en','nb','zh','hi','es','ar','fr','ja','vi'].indexed){
    testWidgets('Favourites Gallery Help shows its actual localized controls ($code)',(tester)async{
      fixture.viewport(tester,const Size(320,780),scale:2);
      app.selectAppLanguage(code);
      final dark=i.isOdd;
      app.appearance.value=dark?'Dark':'Light';
      fixture.mockSettings(appearance:app.appearance.value);
      final language=app.currentLanguage,direction=app.currentLanguage.rtl?TextDirection.rtl:TextDirection.ltr;
      expect(language.strings.containsKey(body),isTrue);
      final caption=app.tr(body);
      for(final label in ['Library','Favourites','Gallery view','Grid view']){
        expect(caption,contains(app.tr(label)),reason:'$code: actual UI label');
      }
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(dark?Brightness.dark:Brightness.light),
        builder:(_,child)=>Directionality(textDirection:direction,child:child!),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
      final calls=fixture.calls.length;
      await tester.enterText(find.byKey(const ValueKey('help-search')),app.tr('Gallery view'));
      await tester.pumpAndSettle();
      await fixture.visibleTap(tester,find.byKey(const ValueKey('help-guide-saved')));
      final pager=tester.widget<PageView>(find.byKey(const ValueKey('help-scenes-saved')));
      expect(pager.childrenDelegate.estimatedChildCount,8);
      pager.controller!.jumpToPage(5);await tester.pumpAndSettle();
      final art=find.byKey(const ValueKey('help-art-favourites-gallery'));
      expect(art,findsOneWidget);
      expect(find.text(caption),findsOneWidget,reason:'One concise caption includes both view controls');
      for(final label in ['Library','Favourites','Sent','Projects',app.trFormat('{current} of {total}',{'current':2,'total':3})]){
        expect(find.descendant(of:art,matching:find.text(app.tr(label))),findsWidgets);
      }
      for(final (label,glyph) in [('Grid view',Icons.grid_view_outlined),('Sort and filter',Icons.tune),
        ('Previous photo',direction==TextDirection.rtl?Icons.chevron_right:Icons.chevron_left),
        ('Next photo',direction==TextDirection.rtl?Icons.chevron_left:Icons.chevron_right)]){
        final button=find.descendant(of:art,matching:find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip==app.tr(label)));
        expect(button,findsOneWidget);
        // The rendered glyph is the contract; the theme-aware icon wrapper
        // may sit between the button and the actual Icon widget.
        expect(find.descendant(of:button,matching:find.byIcon(glyph)),findsOneWidget);
        expect(button.hitTestable(),findsNothing,reason:'Illustrations are read-only');
      }
      final page=find.descendant(of:art,matching:find.byKey(const ValueKey('favourites-gallery-pages')));
      expect(tester.widget<PageView>(page).controller!.page,closeTo(1,.01));
      final centre=find.descendant(of:art,matching:find.byKey(const ValueKey('favourites-gallery-transform-help-centre')));
      final side=find.descendant(of:art,matching:find.byKey(const ValueKey('favourites-gallery-transform-help-last')));
      expect(centre,findsOneWidget);expect(side,findsOneWidget);
      expect(tester.widget<Transform>(centre).transform.entry(0,2),closeTo(0,.01));
      expect(tester.widget<Transform>(side).transform.entry(0,2),0);
      expect(tester.widget<Transform>(side).transform.entry(0,0),closeTo(.92,.001));
      expect(find.descendant(of:art,matching:find.byIcon(Icons.favorite)),findsOneWidget);
      expect(find.ancestor(of:art,matching:find.byType(ExcludeSemantics)).evaluate().any((e)=>(e.widget as ExcludeSemantics).excluding),isTrue);
      await fixture.readDetails(tester,caption);
      expect(fixture.calls.length,calls,reason:'No Gallery data or thumbnail requests from Help');
      expect(tester.takeException(),isNull);
      if(code=='en'||code=='nb'){
        await tester.ensureVisible(art);await tester.pumpAndSettle();
        final boundary=tester.renderObject<RenderRepaintBoundary>(art);
        await tester.runAsync(()async{
          final img=await boundary.toImage(pixelRatio:1);
          try{if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir){
            await File('$dir/$code-favourites-gallery.png').writeAsBytes((await img.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());
          }}finally{img.dispose();}
        });
      }
      // The new scene illustrates the same live multi-row room used by
      // Library, with distinct offline artwork and the return control.
      pager.controller!.jumpToPage(6);await tester.pumpAndSettle();
      final museum=find.byKey(const ValueKey('help-art-museum-gallery'));
      expect(museum,findsOneWidget);
      expect(find.descendant(of:museum,matching:find.byKey(const ValueKey('museum-gallery-wall'))),findsOneWidget);
      final a=find.descendant(of:museum,matching:find.byKey(const ValueKey('museum-print-room-a')));
      final b=find.descendant(of:museum,matching:find.byKey(const ValueKey('museum-print-room-b')));
      expect(a,findsOneWidget);expect(b,findsOneWidget);
      final c=find.descendant(of:museum,matching:find.byKey(const ValueKey('museum-print-room-c')));
      expect(c,findsOneWidget);
      expect((tester.getCenter(b).dx-tester.getCenter(a).dx).abs(),greaterThan(10));
      expect(tester.getCenter(c).dy,greaterThan(tester.getCenter(a).dy));
      expect(tester.getRect(a).width,greaterThan(tester.getRect(b).width));
      expect(find.descendant(of:museum,matching:find.byTooltip(app.tr('Focus Carousel'))),findsOneWidget);
      expect(fixture.calls.length,calls);
      if(code=='en'||code=='nb'){
        await tester.ensureVisible(museum);await tester.pumpAndSettle();
        final boundary=tester.renderObject<RenderRepaintBoundary>(museum);
        await tester.runAsync(()async{
          final img=await boundary.toImage(pixelRatio:1);
          try{if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir){
            await File('$dir/$code-museum-gallery.png').writeAsBytes((await img.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());
          }}finally{img.dispose();}
        });
      }
      // The new enlarged-print example uses the actual native detail
      // route without a proof request or an interactive context menu.
      pager.controller!.jumpToPage(7);await tester.pumpAndSettle();
      final detailArt=find.byKey(const ValueKey('help-art-museum-detail'));
      expect(detailArt,findsOneWidget);
      expect(find.descendant(of:detailArt,matching:find.byKey(const ValueKey('museum-artwork-detail'))),findsOneWidget);
      expect(find.descendant(of:detailArt,matching:find.byType(BackButton)),findsOneWidget);
      final menu=find.descendant(of:detailArt,matching:find.byTooltip(app.tr('Project options')));
      expect(menu,findsOneWidget);expect(menu.hitTestable(),findsNothing);
      expect(find.descendant(of:detailArt,matching:find.byType(CircularProgressIndicator)),findsNothing);
      expect(fixture.calls.length,calls);
      if(code=='en'||code=='nb'){
        await tester.ensureVisible(detailArt);await tester.pumpAndSettle();
        final boundary=tester.renderObject<RenderRepaintBoundary>(detailArt);
        await tester.runAsync(()async{
          final img=await boundary.toImage(pixelRatio:1);
          try{if(Platform.environment['HELP_PREVIEW_DIR'] case final String dir){
            await File('$dir/$code-museum-detail.png').writeAsBytes((await img.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());
          }}finally{img.dispose();}
        });
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
