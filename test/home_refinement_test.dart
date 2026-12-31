// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixtures=HomeRefinementFixture();
  final mock=fixtures.mock;
  final size=fixtures.size;
  for(final (width,scale) in [(390.0,1.0),(320.0,2.0)]){
    testWidgets('Home has Favourites but no folder browsing at $width / $scale',(tester)async{
      size(tester,Size(width,844),scale:scale);mock();app.main();await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-browse-folder')),findsNothing);
      expect(find.text('Browse folder'),findsNothing);
      expect(find.byTooltip('Resume gallery'),findsNothing);
      final favourites=find.byKey(const ValueKey('home-favourites'));
      if(favourites.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(favourites,140,scrollable:find.descendant(
          of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
      }
      await tester.ensureVisible(favourites);await tester.pumpAndSettle();
      expect(favourites.hitTestable(),findsOneWidget);
      await tester.tap(favourites);await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-saved-gallery')),findsOneWidget);
      expect(find.byKey(const ValueKey('home-saved-photo-a.e13')),findsOneWidget);
      expect(fixtures.calls.any((call)=>call.method=='list'&&call.arguments==true),isTrue);
      expect(fixtures.calls.where((call)=>call.method=='remove'||call.method=='removeProject'),isEmpty);
      expect(tester.takeException(),isNull);
    });
  }
  for(final mode in ['Dark','Light','OLED']){
  testWidgets('Home tap, label and contrast guidelines: $mode',(tester)async{
    final semantics=tester.ensureSemantics();
    try{
    size(tester,const Size(390,844));mock(mode:mode,count:20,savedCount:20);app.main();await tester.pumpAndSettle();
    await expectLater(tester,meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester,meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester,meetsGuideline(textContrastGuideline));
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await expectLater(tester,meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester,meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester,meetsGuideline(textContrastGuideline));
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    await expectLater(tester,meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester,meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester,meetsGuideline(textContrastGuideline));
    await tester.pageBack();await tester.pumpAndSettle();
    await tester.longPress(find.text('OpenReflection'));await tester.pumpAndSettle();
    expect(find.text('Preview timing'),findsOneWidget);
    }finally{semantics.dispose();}
  });
  }
  for(final (viewport,scale,code) in [(const Size(393,851),1.0,'en'),(const Size(320,780),2.0,'ar')]){
    testWidgets('Empty Home Library heading has a full touch target at $viewport / $scale ($code)',(tester)async{
      size(tester,viewport,scale:scale);mock(recent:false,code:code);app.main();await tester.pumpAndSettle();
      final heading=find.byKey(const ValueKey('home-library-heading-action'));
      await tester.ensureVisible(heading);await tester.pumpAndSettle();
      final bounds=tester.getRect(heading);
      expect(bounds.width,greaterThanOrEqualTo(48));
      expect(bounds.height,greaterThanOrEqualTo(48));
      expect(tester.getSize(find.byKey(const ValueKey('home-recent'))).height,greaterThanOrEqualTo(48));
      await tester.tapAt(Offset(bounds.center.dx,bounds.bottom-3));await tester.pumpAndSettle();
      expect(fixtures.calls.any((call)=>call.method=='libraryIndex'),isTrue);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Existing creation actions and two complete image cards are preserved',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    expect(find.text('Create'),findsOneWidget);expect(find.text('Choose photo'),findsOneWidget);
    expect(find.text('Create collage'),findsOneWidget);expect(find.text('Continue editing'),findsOneWidget);
    expect(find.byTooltip('Settings'),findsOneWidget);
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    final images=find.descendant(of:gallery,matching:find.byType(Image));
    expect(images,findsNWidgets(2));
    for(final widget in tester.widgetList<Image>(images)){
      expect(widget.fit,BoxFit.contain);
    }
    final left=tester.getRect(images.first),right=tester.getRect(images.last);
    expect(left.left,lessThan(right.left));expect(right.right,lessThanOrEqualTo(390));
    // The small menu is over the artwork, with a full-sized hit target.
    final menus=find.descendant(of:gallery,matching:find.byType(PopupMenuButton<String>));
    expect(menus,findsNWidgets(2));
    expect(tester.getRect(menus.first).bottom,closeTo(left.bottom,1));
    expect(tester.getSize(menus.first).height,greaterThanOrEqualTo(48));
    expect(find.text('Sunflower study'),findsNothing);expect(find.text('Pastel kimono'),findsNothing);
    expect(find.byKey(const ValueKey('home-recent-range')),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Compact creation actions expose more artwork without reducing tap targets',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    final photo=find.byKey(const ValueKey('home-choose-photo'));
    final collage=find.byKey(const ValueKey('home-create-collage'));
    final a=tester.getRect(photo),b=tester.getRect(collage);
    expect(a.top,b.top);
    expect(a.height,greaterThanOrEqualTo(48));
    expect(a.height,lessThanOrEqualTo(104));
    expect(a.width,greaterThanOrEqualTo(48));expect(b.width,greaterThanOrEqualTo(48));
    final first=find.descendant(of:find.byKey(const ValueKey('home-project-gallery')),matching:find.byType(Image)).first;
    expect(tester.getTopLeft(first).dy,lessThan(440));
    final resume=find.byKey(const ValueKey('home-continue-project'));
    expect(resume.hitTestable(),findsOneWidget);
    expect(tester.widget<TextButton>(resume).onPressed,isNotNull);
    expect(tester.getSize(resume).height,greaterThanOrEqualTo(48));
    expect(tester.takeException(),isNull);
  });
  for(final (width,scale,mode) in [(360.0,1.0,'Dark'),(360.0,1.25,'Dark'),(320.0,1.8,'Light'),(390.0,1.0,'OLED')]){
    testWidgets('Library selector is one row at $width / $scale / $mode',(tester)async{
      size(tester,Size(width,780),scale:scale);mock(mode:mode,count:89);app.main();await tester.pumpAndSettle();
      final recent=find.byKey(const ValueKey('home-recent'));
      final favourites=find.byKey(const ValueKey('home-favourites'));
      final sent=find.byKey(const ValueKey('home-sent'));
      if(recent.hitTestable().evaluate().isEmpty){
        // A fully scaled Home title can push the shelf below the fold.
        // Scroll the vertical dashboard, not its horizontal artwork shelf.
        await tester.scrollUntilVisible(recent,100,scrollable:find.descendant(
          of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
        await tester.ensureVisible(recent);await tester.pumpAndSettle();
      }
      final a=tester.getRect(recent),b=tester.getRect(favourites),c=tester.getRect(sent);
      expect(a.top,b.top);expect(b.top,c.top);expect(a.bottom,b.bottom);expect(b.bottom,c.bottom);
      expect(a.right,b.left);expect(b.right,c.left);
      expect(a.height,greaterThanOrEqualTo(48));expect(a.width,greaterThanOrEqualTo(48));
      expect(b.width,greaterThanOrEqualTo(48));expect(c.width,greaterThanOrEqualTo(48));
      expect(find.text('Recent'),findsOneWidget);expect(find.text('Sent'),findsOneWidget);
      expect(tester.widget<Semantics>(recent).properties.label,'Recent projects');
      expect(tester.widget<Semantics>(sent).properties.label,'Sent photos');
      expect(tester.widget<Semantics>(recent).properties.selected,isTrue);
      if(c.right>width) {
        await tester.ensureVisible(sent);
        await tester.pumpAndSettle();
      }
      await tester.tap(sent);await tester.pumpAndSettle();
      expect(tester.widget<Semantics>(sent).properties.selected,isTrue);
      expect(tester.takeException(),isNull);
    });
  }
  for(final (viewport,columns) in [(const Size(280,700),1),(const Size(360,800),2),
      (const Size(600,900),3),(const Size(800,1024),4)]){
    testWidgets('Complete artwork cards at ${viewport.width} logical pixels',(tester)async{
      size(tester,viewport);mock(count:20,savedCount:20);app.main();await tester.pumpAndSettle();
      final gallery=find.byKey(const ValueKey('home-project-gallery'));
      final range=find.byKey(const ValueKey('home-recent-range'));
      expect(tester.widget<Text>(range).data,'1–$columns / 20');
      final bounds=tester.getRect(gallery);
      final first=find.byKey(const ValueKey('home-open-project-a'));
      final last=find.byKey(ValueKey('home-open-project-${columns==1?'a':columns==2?'b':'p${columns-1}'}'));
      expect(tester.getRect(first).left,closeTo(bounds.left,.1));
      expect(tester.getRect(last).right,closeTo(bounds.right,.1));
      final label=tester.widget<Semantics>(first).properties;
      expect(label.label,'Sunflower study');expect(label.button,isTrue);expect(label.onTap,isNotNull);
      await tester.ensureVisible(find.byKey(const ValueKey('home-recent-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-recent-next')));await tester.pumpAndSettle();
      expect(tester.widget<Text>(range).data,'${columns+1}–${columns*2} / 20');
      final favourite=find.byKey(const ValueKey('home-favourites'));
      await tester.ensureVisible(favourite);await tester.pumpAndSettle();
      await tester.tap(favourite);await tester.pumpAndSettle();
      final savedRange=find.byKey(const ValueKey('home-saved-range'));
      expect(tester.widget<Text>(savedRange).data,'1–$columns / 20');
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Landscape puts creation beside artwork and leaves first image visible',(tester)async{
    size(tester,const Size(844,390));mock(count:20);app.main();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-landscape-layout')),findsOneWidget);
    final creation=tester.getRect(find.byKey(const ValueKey('home-choose-photo')));
    final gallery=tester.getRect(find.byKey(const ValueKey('home-project-gallery')));
    expect(creation.right,lessThan(gallery.left));
    expect(gallery.top,lessThan(250));
    expect(find.byKey(const ValueKey('home-open-project-a')).hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
