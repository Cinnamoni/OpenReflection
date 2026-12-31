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
  final calls=fixtures.calls;
  final png=fixtures.png;
  testWidgets('Metadata-only project index lazily loads and shares thumbnails across Home and Manage',(tester)async{
    size(tester,const Size(390,844));mock(count:89,lazyProjects:true,failProjectThumb:'b');
    app.main();await tester.pumpAndSettle();
    expect(find.text('89 projects'),findsOneWidget);
    final reads=calls.where((c)=>c.method=='projectThumb');
    expect(reads.length,greaterThanOrEqualTo(2));expect(reads.length,lessThan(10));
    expect(find.byIcon(Icons.broken_image_outlined),findsOneWidget);
    final firstReads=reads.where((c)=>c.arguments=='a').length;
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    expect(reads.where((c)=>c.arguments=='a').length,firstReads);
    await tester.enterText(find.byType(TextField),'Illustration 89');await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('manage-project-p88')),findsOneWidget);
    expect(reads.where((c)=>c.arguments=='p88').length,1);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(reads.where((c)=>c.arguments=='a').length,firstReads);
    expect(reads.length,lessThan(30));
    expect(tester.takeException(),isNull);
  });
  for(final manage in [false,true]){
    for(final missing in [false,true]){
      testWidgets('One project thumbnail can retry from either gallery (Manage: $manage, missing: $missing)',(tester)async{
        size(tester,const Size(390,844));mock(count:2,lazyProjects:true,failProjectThumb:'b',
          recoverProjectThumb:true,nullProjectThumb:missing);
        app.main();await tester.pumpAndSettle();
        int reads(String id)=>calls.where((c)=>c.method=='projectThumb'&&c.arguments==id).length;
        final retry=find.byKey(const ValueKey('retry-project-thumbnail-b'));
        expect(retry,findsOneWidget);expect(reads('a'),1);expect(reads('b'),1);
        if(manage){await tester.tap(find.text('Manage'));await tester.pumpAndSettle();}
        expect(retry.hitTestable(),findsOneWidget);
        final semantics=tester.ensureSemantics();
        try{
          await expectLater(tester,meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester,meetsGuideline(androidTapTargetGuideline));
        }finally{semantics.dispose();}
        await tester.tap(retry);await tester.pumpAndSettle();
        expect(retry,findsNothing);expect(reads('a'),1);expect(reads('b'),2);
        expect(calls.where((c)=>c.method=='openProject'),isEmpty);
        if(manage){await tester.pageBack();await tester.pumpAndSettle();}
        else{
          await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
          await tester.pageBack();await tester.pumpAndSettle();
        }
        expect(retry,findsNothing);expect(reads('b'),2);
        expect(tester.takeException(),isNull);
      });
    }
  }
  testWidgets('Changed thumbnail revision reloads only the affected project',(tester)async{
    size(tester,const Size(390,844));mock(count:2,lazyProjects:true,changeProjectRevision:true);
    app.main();await tester.pumpAndSettle();
    int reads(String id)=>calls.where((c)=>c.method=='projectThumb'&&c.arguments==id).length;
    expect(reads('a'),1);expect(reads('b'),1);
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(reads('a'),2);expect(reads('b'),1);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Twenty projects show count and a four-column Manage grid',(tester)async{
    size(tester,const Size(390,844));mock(count:20);app.main();await tester.pumpAndSettle();
    expect(find.text('20 projects'),findsOneWidget);
    final carousel=find.descendant(of:find.byKey(const ValueKey('home-project-gallery')),
      matching:find.byType(Scrollable));
    final position=tester.state<ScrollableState>(carousel).position;
    position.jumpTo(position.maxScrollExtent);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-open-project-p19')),findsOneWidget);
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    expect(grid,findsOneWidget);expect(find.text('20 projects'),findsOneWidget);
    final a=find.byKey(const ValueKey('manage-project-a')),b=find.byKey(const ValueKey('manage-project-b'));
    expect(tester.getTopLeft(a).dy,tester.getTopLeft(b).dy);
    expect(find.descendant(of:a,matching:find.byType(Text)),findsNothing);
    expect(tester.getSize(a).height,closeTo(tester.getSize(a).width*4/3,.1));
    final menu=find.descendant(of:a,matching:find.byType(PopupMenuButton<String>));
    expect(tester.getSize(menu).height,greaterThanOrEqualTo(48));
    expect(tester.getTopLeft(b).dx,greaterThan(tester.getTopLeft(a).dx));
    expect(tester.getTopLeft(find.byKey(const ValueKey('manage-project-p3'))).dy,tester.getTopLeft(a).dy);
    expect(tester.getTopLeft(find.byKey(const ValueKey('manage-project-p4'))).dy,greaterThan(tester.getTopLeft(a).dy));
    await tester.enterText(find.byType(TextField),'Illustration 20');await tester.pumpAndSettle();
    expect(find.text('1 / 20 projects'),findsOneWidget);
    expect(find.descendant(of:grid,matching:find.text('Illustration 20')),findsNothing);
    final tile=find.byKey(const ValueKey('manage-project-p19'));
    final picture=find.descendant(of:tile,matching:find.byType(Image));
    await tester.longPress(picture);await tester.pumpAndSettle();
    expect(find.byTooltip('Delete selected'),findsOneWidget);
    await tester.tap(find.byTooltip('Deselect'));await tester.pumpAndSettle();
    expect(find.byTooltip('Delete selected'),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Long Recent shelf supports page navigation and remembers its place',(tester)async{
    size(tester,const Size(390,844));mock(count:20);app.main();await tester.pumpAndSettle();
    final range=find.byKey(const ValueKey('home-recent-range'));
    final next=find.byKey(const ValueKey('home-recent-next'));
    final previous=find.byKey(const ValueKey('home-recent-previous'));
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
    expect(tester.widget<Text>(range).data,'1–2 / 20');
    expect(tester.widget<IconButton>(previous).onPressed,isNull);
    await tester.tap(next);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'3–4 / 20');
    final offset=position().pixels;
    expect(offset,greaterThan(0));
    // Changing collection tabs must not lose the horizontal browse position.
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-recent')));await tester.pumpAndSettle();
    expect(position().pixels,closeTo(offset,1));
    expect(tester.widget<Text>(range).data,'3–4 / 20');
    await tester.tap(previous);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'1–2 / 20');
    position().jumpTo(position().maxScrollExtent);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'19–20 / 20');
    expect(tester.widget<IconButton>(next).onPressed,isNull);
    expect(find.byKey(const ValueKey('home-open-project-p19')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  for(final projects in [true,false]){
    testWidgets('Home keeps the same artwork across resize and rotation (projects: $projects)',(tester)async{
      size(tester,const Size(390,844));mock(count:20,savedCount:20);app.main();await tester.pumpAndSettle();
      if(!projects){await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();}
      final gallery=find.byKey(ValueKey(projects?'home-project-gallery':'home-saved-gallery'));
      final range=find.byKey(ValueKey(projects?'home-recent-range':'home-saved-range'));
      final next=find.byKey(ValueKey(projects?'home-recent-next':'home-saved-next'));
      for(int i=0;i<3;i++){await tester.tap(next);await tester.pumpAndSettle();}
      expect(tester.widget<Text>(range).data,'7–8 / 20');
      final anchor=find.byKey(ValueKey(projects?'home-open-project-p6':'home-saved-photo-f6.e13'));
      expect(anchor.hitTestable(),findsOneWidget);
      // The three-column portrait layout keeps the same first artwork.
      tester.view.physicalSize=const Size(560,844);await tester.pumpAndSettle();
      expect(tester.widget<Text>(range).data,'7–9 / 20');
      expect(anchor.hitTestable(),findsOneWidget);
      // Short landscape can now retain all three cards beside the rail.
      tester.view.physicalSize=const Size(844,390);await tester.pumpAndSettle();
      expect(tester.widget<Text>(range).data,'7–9 / 20');
      expect(anchor.hitTestable(),findsOneWidget);
      tester.view.physicalSize=const Size(390,844);await tester.pumpAndSettle();
      expect(tester.widget<Text>(range).data,'7–8 / 20');
      expect(anchor.hitTestable(),findsOneWidget);
      // A fractional horizontal drag is retained, not snapped to a page.
      final pos=tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
      pos.jumpTo(pos.pixels+20);await tester.pumpAndSettle();
      final offset=pos.pixels;
      tester.view.physicalSize=const Size(560,844);await tester.pumpAndSettle();
      tester.view.physicalSize=const Size(390,844);await tester.pumpAndSettle();
      final resized=tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
      expect(resized.pixels,closeTo(offset,.1));
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Deleting a different saved photo does not reset the browsed artwork',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20,removeSucceeds:true);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    final next=find.byKey(const ValueKey('home-saved-next'));
    for(int i=0;i<3;i++){await tester.tap(next);await tester.pumpAndSettle();}
    final range=find.byKey(const ValueKey('home-saved-range'));
    final anchor=find.byKey(const ValueKey('home-saved-photo-f6.e13'));
    expect(tester.widget<Text>(range).data,'7–8 / 20');
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('saved-library-options-f0.e13')));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'6–7 / 19');
    expect(anchor.hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Manage searches all projects and expands to fit large text',(tester)async{
    size(tester,const Size(320,780),scale:1.8);mock(count:30,olderTags:true);app.main();await tester.pumpAndSettle();
    final manage=find.text('Manage');
    if(manage.evaluate().isEmpty)await tester.scrollUntilVisible(manage,120,scrollable:find.descendant(
      of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(manage);await tester.pumpAndSettle();
    await tester.tap(manage.hitTestable());await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    final scope=find.byKey(const ValueKey('manage-projects-scope'));
    expect(find.text('24 / 30 projects'),findsOneWidget);
    expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,24);
    expect((tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount,2);
    await tester.enterText(find.byType(TextField),'Illustration 30');await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('manage-project-p29')),findsOneWidget);
    expect(find.text('All projects'),findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));await tester.pumpAndSettle();
    expect(find.text('24 / 30 projects'),findsOneWidget);
    // A favourite and an album which exist only outside the recent 24
    // must remain discoverable without flipping the scope manually.
    await tester.tap(find.byTooltip('Favourites'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('manage-project-p29')),findsOneWidget);
    await tester.tap(find.byTooltip('Favourites'));await tester.pumpAndSettle();
    final archive=find.widgetWithText(FilterChip,'Archived artwork');
    await tester.ensureVisible(archive);await tester.pumpAndSettle();
    await tester.tap(archive.hitTestable());await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('manage-project-p29')),findsOneWidget);
    await tester.tap(archive);await tester.pumpAndSettle();
    await tester.tap(scope);await tester.pumpAndSettle();
    expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,30);
    expect(calls.where((call)=>call.method=='removeProject'),isEmpty);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Manage clears all filters and restores the original Recent or All scope',(tester)async{
    size(tester,const Size(390,844));mock(count:30,olderTags:true);app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    final clear=find.byKey(const ValueKey('manage-clear-filters'));
    final scope=find.byKey(const ValueKey('manage-projects-scope'));
    final search=find.byType(TextField);
    int count()=>tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount!;
    expect(count(),24);expect(clear,findsNothing);
    final album=find.widgetWithText(FilterChip,'Archived artwork');
    await tester.tap(find.byTooltip('Favourites'));await tester.pumpAndSettle();
    expect(count(),1);
    await tester.tap(find.byType(DropdownButton<String>));await tester.pumpAndSettle();
    await tester.tap(find.text('Name').last);await tester.pumpAndSettle();
    await tester.ensureVisible(album);await tester.tap(album);await tester.pumpAndSettle();
    expect(find.byTooltip('Favourites').hitTestable(),findsOneWidget);
    expect(find.byType(DropdownButton<String>).hitTestable(),findsOneWidget);
    await tester.enterText(search,'Illustration 30');await tester.pumpAndSettle();
    expect(count(),1);expect(clear.hitTestable(),findsOneWidget);
    await tester.tap(clear);await tester.pumpAndSettle();
    expect(count(),24);expect(tester.widget<TextField>(search).controller!.text,isEmpty);
    expect(tester.widget<DropdownButton<String>>(find.byType(DropdownButton<String>)).value,'Recent');
    expect(tester.widget<FilterChip>(album).selected,isFalse);
    expect(clear,findsNothing);
    await tester.tap(scope);await tester.pumpAndSettle();
    expect(count(),30);
    await tester.enterText(search,'no such artwork');await tester.pumpAndSettle();
    expect(find.text('No matching projects'),findsOneWidget);expect(grid,findsNothing);
    expect(clear.hitTestable(),findsOneWidget);
    await tester.tap(clear);await tester.pumpAndSettle();
    expect(count(),30);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Manage distinguishes an empty project collection from a filtered search',(tester)async{
    size(tester,const Size(390,844));mock(removeProjectSucceeds:true);app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    Finder image(String id)=>find.descendant(of:find.byKey(ValueKey('manage-project-$id')),matching:find.byType(Image));
    await tester.longPress(image('a'));await tester.pumpAndSettle();
    await tester.tap(image('b'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete selected'));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    expect(find.text('No recent projects'),findsOneWidget);expect(find.text('No matching projects'),findsNothing);
    expect(find.byKey(const ValueKey('manage-clear-filters')),findsNothing);
    await tester.tap(find.text('Back to Home'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    expect(find.text('No recent projects'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Filter recovery stays accessible at narrow width and large Bokmål text',(tester)async{
    size(tester,const Size(320,780),scale:1.8);mock(count:30,nb:true,olderTags:true);
    app.main();await tester.pumpAndSettle();
    final manage=find.text('Administrer');
    if(manage.evaluate().isEmpty)await tester.scrollUntilVisible(manage,120,scrollable:find.descendant(
      of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(manage);await tester.pumpAndSettle();
    expect(manage.hitTestable(),findsOneWidget);
    await tester.tap(manage);await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Favoritter'));await tester.pumpAndSettle();
    final clear=find.byKey(const ValueKey('manage-clear-filters'));
    expect(clear.hitTestable(),findsOneWidget);
    expect(tester.getSize(clear).width,greaterThanOrEqualTo(47.99));
    await tester.tap(clear);await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'xyz');await tester.pumpAndSettle();
    expect(find.text('Ingen samsvarende prosjekter'),findsOneWidget);
    await tester.ensureVisible(clear);await tester.tap(clear);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('manage-project-grid')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Library tabs load on demand and open the correct saved photos',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    expect(calls.where((call)=>call.method=='list'),isEmpty);
    final favourite=find.byKey(const ValueKey('home-favourites'));
    final recent=find.byKey(const ValueKey('home-recent'));
    final sent=find.byKey(const ValueKey('home-sent'));
    await tester.tap(favourite);await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(favourite).properties.selected,isTrue);
    expect(calls.where((call)=>call.method=='list').last.arguments,isTrue);
    expect(find.text('Continue editing'),findsNothing);
    final gallery=find.byKey(const ValueKey('home-saved-gallery'));
    final photo=find.descendant(of:gallery,matching:find.byType(Image));
    expect(photo,findsNWidgets(2));
    await tester.tap(photo.first);await fixtures.settleSavedReview(tester);
    expect(find.byType(app.Review),findsOneWidget);
    expect(calls.where((call)=>call.method=='saved').last.arguments,{'name':'a.e13','stars':true});
    await tester.pageBack();await tester.pumpAndSettle();
    await tester.tap(sent);await tester.pumpAndSettle();
    expect(calls.where((call)=>call.method=='list').last.arguments,isFalse);
    expect(tester.widget<Semantics>(sent).properties.selected,isTrue);
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    expect(tester.widget<app.LibraryGrid>(find.byType(app.LibraryGrid)).stars,isFalse);
    await tester.pageBack();await tester.pumpAndSettle();
    await tester.tap(recent);await tester.pumpAndSettle();
    expect(find.text('Continue editing'),findsOneWidget);
    expect(find.byKey(const ValueKey('home-project-gallery')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Long saved shelves are lazy, complete and remember their own positions',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20);app.main();await tester.pumpAndSettle();
    expect(calls.where((call)=>call.method=='list'),isEmpty);
    final fav=find.byKey(const ValueKey('home-favourites'));
    final sent=find.byKey(const ValueKey('home-sent'));
    final range=find.byKey(const ValueKey('home-saved-range'));
    final next=find.byKey(const ValueKey('home-saved-next'));
    final gallery=find.byKey(const ValueKey('home-saved-gallery'));
    ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
    await tester.tap(fav);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'1–2 / 20');
    final firstThumbs=calls.where((call)=>call.method=='thumb').length;
    expect(firstThumbs,greaterThanOrEqualTo(2));expect(firstThumbs,lessThan(20));
    await tester.tap(next);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'3–4 / 20');
    final favOffset=position().pixels;
    await tester.tap(sent);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'1–2 / 20');
    position().jumpTo(position().maxScrollExtent);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'19–20 / 20');
    expect(tester.widget<IconButton>(next).onPressed,isNull);
    final last=find.byKey(const ValueKey('home-saved-photo-s19.e13'));
    expect(last.hitTestable(),findsOneWidget);
    expect(calls.where((call)=>call.method=='thumb'&&call.arguments['name']=='s19.e13'),isNotEmpty);
    await tester.tap(last);await fixtures.settleSavedReview(tester);
    expect(calls.where((call)=>call.method=='saved').last.arguments,{'name':'s19.e13','stars':false});
    await tester.pageBack();await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'19–20 / 20');
    await tester.tap(fav);await tester.pumpAndSettle();
    expect(position().pixels,closeTo(favOffset,1));
    expect(tester.widget<Text>(range).data,'3–4 / 20');
    expect(tester.takeException(),isNull);
  });
  testWidgets('Warm saved tabs reuse lists and loaded preview bytes without a loading flash',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20);app.main();await tester.pumpAndSettle();
    final fav=find.byKey(const ValueKey('home-favourites'));
    final sent=find.byKey(const ValueKey('home-sent'));
    final gallery=find.byKey(const ValueKey('home-saved-gallery'));
    Future<void> decoded()async{
      final images=find.descendant(of:gallery,matching:find.byType(Image));
      final elements=images.evaluate().toList();
      await tester.runAsync(()=>Future.wait([
        for(final element in elements)precacheImage((element.widget as Image).image,element),
      ]));
      await tester.pumpAndSettle();
    }
    await tester.tap(fav);await tester.pumpAndSettle();await decoded();
    await tester.tap(sent);await tester.pumpAndSettle();await decoded();
    final reads=calls.where((c)=>c.method=='thumb').length;
    expect(calls.where((c)=>c.method=='list').length,2);
    for(int i=0;i<5;i++){
      for(final tab in [fav,sent]){
        await tester.tap(tab);await tester.pump();
        expect(gallery,findsOneWidget);
        expect(find.byKey(const ValueKey('home-saved-loading')),findsNothing);
        expect(find.descendant(of:gallery,matching:find.byIcon(Icons.hourglass_empty_rounded)),findsNothing);
        await tester.pumpAndSettle();
      }
    }
    expect(calls.where((c)=>c.method=='list').length,2);
    expect(calls.where((c)=>c.method=='thumb').length,reads);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Home warm thumbnail cache remains bounded after browsing an 89-photo shelf',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:89);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    final gallery=find.byKey(const ValueKey('home-saved-gallery'));
    final position=tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
    final step=position.viewportDimension*2.5;
    int firstReads()=>calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='f0.e13').length;
    expect(firstReads(),1);
    for(int i=1;i<=8;i++){
      position.jumpTo((i*step).clamp(0.0,position.maxScrollExtent).toDouble());
      await tester.pumpAndSettle();
    }
    expect(calls.where((c)=>c.method=='thumb').length,greaterThan(24));
    position.jumpTo(0);await tester.pumpAndSettle();
    expect(firstReads(),2,reason:'Old thumbnail bytes were evicted rather than kept for the full collection.');
    expect(calls.where((c)=>c.method=='list').length,1);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Rapid return to a saved photo measures pending thumbnail requests',(tester)async{
    final held=Completer<Uint8List>();
    try {
      size(tester,const Size(390,844));
      mock(savedCount:89,heldThumbs:held);
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-favourites')));
      await tester.pumpAndSettle();
      final gallery=find.byKey(const ValueKey('home-saved-gallery'));
      final position=tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
      Set<String> names()=>calls.where((c)=>c.method=='thumb').map((c)=>c.arguments['name'] as String).toSet();
      int firstReads()=>calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='f0.e13').length;
      expect(firstReads(),1);
      final step=position.viewportDimension/2;
      for(var i=1;i<=60&&names().length<=24;i++){
        position.jumpTo((i*step).clamp(0.0,position.maxScrollExtent).toDouble());
        await tester.pump(const Duration(milliseconds:16));
      }
      final uniqueBeforeReturn=names().length;
      final readsBeforeReturn=calls.where((c)=>c.method=='thumb').length;
      expect(uniqueBeforeReturn,inInclusiveRange(25,32),reason:'Exercise a short return just past the 24-entry cache.');
      position.jumpTo(0);await tester.pump(const Duration(milliseconds:16));await tester.pump();
      print('Pending thumbnail trace: unique before return=$uniqueBeforeReturn, reads before return=$readsBeforeReturn, first photo reads after return=${firstReads()}');
      expect(firstReads(),1,reason:'Short reversals reuse the still-pending request.');
      expect(find.byKey(const ValueKey('home-saved-photo-f0.e13')).hitTestable(),findsOneWidget);
    } finally {
      held.complete(png);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(),isNull);
  });
  for(final settleBeforeReturn in [false,true]){
    testWidgets('Pending saved-photo reuse is bounded and drops settled requests (settled=$settleBeforeReturn)',(tester)async{
      final held=Completer<Uint8List>();
      try{
        size(tester,const Size(390,844));
        mock(savedCount:89,heldThumbs:held);
        app.main();await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
        final gallery=find.byKey(const ValueKey('home-saved-gallery'));
        final position=tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
        Set<String> names()=>calls.where((c)=>c.method=='thumb').map((c)=>c.arguments['name'] as String).toSet();
        int firstReads()=>calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='f0.e13').length;
        expect(firstReads(),1);
        final step=position.viewportDimension/2;
        final target=settleBeforeReturn?25:45;
        for(var i=1;i<=80&&names().length<target;i++){
          position.jumpTo((i*step).clamp(0.0,position.maxScrollExtent).toDouble());
          await tester.pump(const Duration(milliseconds:16));
        }
        expect(names().length,greaterThanOrEqualTo(target));
        if(settleBeforeReturn){held.complete(png);await tester.pumpAndSettle();}
        position.jumpTo(0);await tester.pump(const Duration(milliseconds:16));await tester.pump();
        expect(firstReads(),2,reason:settleBeforeReturn?'Evicted completed bytes must not be retained.':'Pending retention must stay bounded.');
      }finally{
        if(!held.isCompleted)held.complete(png);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Full saved library reuses a pending thumbnail on a short reversal',(tester)async{
    final held=Completer<Uint8List>();
    try{
      size(tester,const Size(390,844));mock(savedCount:89,heldThumbs:held);
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
      await tester.tap(find.text('View all'));await tester.pumpAndSettle();
      final grid=find.descendant(of:find.byType(app.LibraryGrid),matching:find.byType(GridView));
      final position=tester.state<ScrollableState>(find.descendant(of:grid,matching:find.byType(Scrollable))).position;
      Set<String> names()=>calls.where((c)=>c.method=='thumb').map((c)=>c.arguments['name'] as String).toSet();
      int firstReads()=>calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='f0.e13').length;
      final initialReads=firstReads();
      expect(initialReads,greaterThanOrEqualTo(1));
      final step=position.viewportDimension/4;
      for(var i=1;i<=80&&names().length<=40;i++){
        position.jumpTo((i*step).clamp(0.0,position.maxScrollExtent).toDouble());
        await tester.pump(const Duration(milliseconds:16));
      }
      expect(names().length,inInclusiveRange(41,48));
      position.jumpTo(0);await tester.pump(const Duration(milliseconds:16));await tester.pump();
      print('Full library pending trace: unique before return=${names().length}, first photo reads before=$initialReads, after=${firstReads()}');
      expect(firstReads(),initialReads);
    }finally{
      held.complete(png);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(),isNull);
  });
}
